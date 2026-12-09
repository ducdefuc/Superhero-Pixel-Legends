--!strict
-- Rocket Vermin's Grenade Barrage (designed by Codex, batch 9): braced in his wide crouch, he blinks
-- the scope and lights the launcher's four chambers one by one. The launcher fires one quad flash
-- and the crouch squashes down with the kick. A single cluster round (a blue core in a spinning
-- orange casing) climbs up and forward and levels out just in front of the front enemy, over the
-- heads. There the casing breaks away in two sprays of chips and lets go one blue grenade per enemy;
-- each slides over the line to above its own enemy and dives for its ribs. Front to back, each one
-- airbursts at rib height (that enemy's hit), a flat blue pressure ring spreads under it and smoke
-- rolls away behind it. The front one is the heavy airburst with two puffs rolling apart, and the
-- impact. Then a small puff slips up from the launcher, the scope blinks and he eases up.
-- Pieces: chamber, quadFlash, core, casing, chips, airburst, heavyAirburst, pressureRing, smoke.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

-- Points on his ultimate pose (his widths across, heights up): the scope, the four chambers in the
-- order they light, and the middle of the launcher's face.
local SCOPE = Vector2.new(0.04, 0.68)
local CHAMBERS = {
	Vector2.new(0.09, 0.53),
	Vector2.new(0.21, 0.56),
	Vector2.new(0.12, 0.42),
	Vector2.new(0.24, 0.45),
}
local FACE = Vector2.new(0.17, 0.49)
-- When the scope blinks, each chamber lights, and the round fires.
local SCOPE_BLINK = 0.04
local CHAMBER_TIMES = { 0.08, 0.14, 0.2, 0.26 }
local FIRE_TIME = 0.36
-- The kick: he squashes this much (share of his height) and is back up by KICK_BACK.
local SQUASH = 0.06
local KICK_BACK = 0.58
-- The face tilts up this many degrees in his pose.
local FACE_TILT = -14
-- The round splits at SPLIT_TIME, SPLIT_AHEAD in front of the front enemy and clearing the highest
-- head by OVER_HEADS (hero heights).
local SPLIT_TIME = 0.68
local SPLIT_AHEAD = 0.3
local OVER_HEADS = 0.2
-- The hits: the front enemy's at FIRST_HIT, then HIT_GAP apart; each grenade dives for DIVE_TIME
-- to a point RIBS up its enemy (hero heights).
local FIRST_HIT = 0.9
local HIT_GAP = 0.1
local DIVE_TIME = 0.11
local RIBS = 0.52
-- Sizes against the pieces' own: a chamber (0.22), a released grenade (0.58), the airburst ring
-- squashed flat (hero heights across and tall), smoke at the muzzle.
local CHAMBER = 0.18 / 0.22
local GRENADE = 0.46 / 0.58
local RING = Vector2.new(1.1, 0.2)
local FRONT_RING = Vector2.new(1.5, 0.26)
local MUZZLE_SMOKE = 0.42 / 0.68
-- The close: no earlier than CLOSE_AT, CLOSE_TIME long.
local CLOSE_AT = 1.4
local CLOSE_TIME = 0.38

local GrenadeBarrage = {}

local function scaled(piece: Piece, scale: number): UDim2
	return UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * scale)
end

-- `point` moved `across` and `up` hero heights (forward and up are plus).
local function offset(point: UDim2, height: number, across: number, up: number): UDim2
	return FighterScene.fromFeet(point, height, Vector2.new(across, up))
end

-- A puff of smoke at `at` that swells, rolls `drift` hero heights across (and a little up) and fades.
local function puff(
	layer: Frame,
	piece: Piece?,
	at: UDim2,
	height: number,
	delay: number,
	scale: number,
	drift: number,
	rise: number
)
	if piece == nil then
		return
	end
	FighterScene.after(layer, delay, function()
		local label = FighterScene.image("Smoke", piece, 1, layer)
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Position = at
		label.Size = scaled(piece, scale)
		label.ImageTransparency = 0.2
		FighterScene.grow(label, 0.5, 1.15, 0.3)
		FighterScene.tween(label, 0.38, {
			Position = offset(at, height, drift, rise),
			ImageTransparency = 1,
		}, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		task.delay(0.38, label.Destroy, label)
	end)
end

function GrenadeBarrage.play(scene: Scene)
	local pieces = scene.pieces
	local height = scene.hero.height
	local home = scene.home()

	-- The enemies front to back.
	local order = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a, b)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local count = #order
	local lastHit = FIRST_HIT + math.max(0, count - 1) * HIT_GAP
	local closeAt = math.max(CLOSE_AT, lastHit + 0.22)
	local doneTime = closeAt + CLOSE_TIME
	local holder = FighterScene.holder(scene.effectLayer, "GrenadeBarrage", doneTime + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "GrenadeBarrageFloor", doneTime + 0.3)
	local face = scene.onHero(FACE)
	local scope = scene.onHero(SCOPE)

	-- A copy of him braced at home that squashes with the kick and eases up at the end.
	scene.setHidden(true)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	local frame = flyer.frame
	local size = frame.Size
	FighterScene.after(holder, FIRE_TIME, function()
		FighterScene.tween(
			frame,
			0.05,
			{ Size = UDim2.fromScale(size.X.Scale * (1 + SQUASH / 2), size.Y.Scale * (1 - SQUASH)) }
		)
		FighterScene.tweenLater(0.05, frame, KICK_BACK - FIRE_TIME - 0.05, { Size = size }, Enum.EasingStyle.Back)
	end)
	FighterScene.after(holder, doneTime, function()
		frame:Destroy()
		scene.setHidden(false)
	end)
	task.delay(doneTime + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)

	-- The scope blinks, then the chambers light one by one and stay lit until he fires.
	local chamber = pieces.chamber
	FighterScene.pop(holder, "Scope", chamber, scope, SCOPE_BLINK, { from = 0.4, to = 1, time = 0.12, zIndex = 6 })
	if chamber then
		for index, at in CHAMBERS do
			local lightAt = CHAMBER_TIMES[index]
			FighterScene.after(holder, lightAt, function()
				local label = FighterScene.image("Chamber", chamber, 6, holder)
				label.Position = scene.onHero(at)
				label.Size = scaled(chamber, CHAMBER)
				FighterScene.grow(label, 0.3, 1, 0.06, Enum.EasingStyle.Back)
				task.delay(FIRE_TIME - lightAt + 0.02, label.Destroy, label)
			end)
		end
	end

	-- The quad flash at the face as he fires.
	FighterScene.pop(holder, "QuadFlash", pieces.quadFlash, face, FIRE_TIME, {
		from = 0.5,
		to = 1.1,
		time = 0.24,
		zIndex = 6,
		rotation = FACE_TILT,
	})

	-- Where the round splits: in front of the front enemy, over the highest head.
	local front = if count > 0 then scene.targets[order[1]] else nil
	local top = home.Y.Scale - height
	for _, spot in scene.targets do
		top = math.min(top, spot.feet.Y.Scale - spot.height)
	end
	local core, casing = pieces.core, pieces.casing
	local coreHalf = if core then core.size.Y.Scale / 2 else 0.29 * height
	local split = if front
		then UDim2.fromScale(front.feet.X.Scale - SPLIT_AHEAD * height / ASPECT, top - OVER_HEADS * height - coreHalf)
		else offset(face, height, 1.2, 0.4)

	-- The cluster round climbs up and forward, spinning half a turn, and levels out at the split.
	local flight = SPLIT_TIME - FIRE_TIME
	for _, part in { { name = "Casing", piece = casing, z = 4 }, { name = "Core", piece = core, z = 5 } } do
		local piece = part.piece
		if piece then
			FighterScene.after(holder, FIRE_TIME, function()
				local label = FighterScene.image(part.name, piece, part.z, holder)
				label.Position = face
				FighterScene.grow(label, 0.4, 1, 0.1)
				FighterScene.tween(label, flight, { Position = split }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				FighterScene.tween(label, flight, { Rotation = 180 }, Enum.EasingStyle.Linear)
				if part.name == "Casing" then
					-- The casing breaks away: it swells and fades as the chips fly.
					FighterScene.tweenLater(
						flight,
						label,
						0.14,
						{ ImageTransparency = 1, Rotation = 260 },
						Enum.EasingStyle.Linear
					)
					task.delay(flight + 0.14, label.Destroy, label)
				else
					task.delay(flight, label.Destroy, label)
				end
			end)
		end
	end
	local chips = pieces.chips
	if chips then
		for _, way in { Vector2.new(-0.42, 0.3), Vector2.new(0.36, -0.22), Vector2.new(0.1, 0.42) } do
			FighterScene.after(holder, SPLIT_TIME, function()
				local label = FighterScene.image("Chips", chips, 5, holder)
				label.Position = split
				label.Rotation = math.deg(math.atan2(-way.Y, way.X))
				FighterScene.tween(
					label,
					0.22,
					{ Position = offset(split, height, way.X, way.Y), ImageTransparency = 1 },
					Enum.EasingStyle.Quad
				)
				task.delay(0.22, label.Destroy, label)
			end)
		end
	end

	-- One grenade per enemy slides over to above it, then dives for its ribs and airbursts.
	local ring = pieces.pressureRing
	for rank, index in order do
		local spot: Spot = scene.targets[index]
		local first = rank == 1
		local landAt = FIRST_HIT + (rank - 1) * HIT_GAP
		local ribs = offset(spot.feet, height, 0, RIBS)
		local over = UDim2.fromScale(ribs.X.Scale, split.Y.Scale)
		if core then
			FighterScene.after(holder, SPLIT_TIME, function()
				local label = FighterScene.image("Grenade", core, 5, holder)
				label.Position = split
				label.Size = scaled(core, GRENADE)
				local slide = landAt - DIVE_TIME - SPLIT_TIME
				FighterScene.tween(label, slide, { Position = over }, Enum.EasingStyle.Sine)
				FighterScene.tweenLater(
					slide,
					label,
					DIVE_TIME,
					{ Position = ribs },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				task.delay(landAt - SPLIT_TIME, label.Destroy, label)
			end)
		end
		FighterScene.after(holder, landAt, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if first then
				scene.impact(ribs)
			end
		end)
		FighterScene.pop(holder, "Airburst", if first then pieces.heavyAirburst else pieces.airburst, ribs, landAt, {
			from = 0.3,
			to = 1,
			time = if first then 0.42 else 0.32,
			zIndex = 6,
		})
		if ring then
			FighterScene.after(ground, landAt, function()
				local label = FighterScene.image("PressureRing", ring, 1, ground)
				label.Position = spot.feet
				local flat = if first then FRONT_RING else RING
				label.Size = UDim2.fromScale(flat.X * height / ASPECT, flat.Y * height)
				FighterScene.grow(label, 0.3, 1, 0.14)
				FighterScene.fade(label, 0.16, 0.12)
				task.delay(0.3, label.Destroy, label)
			end)
		end
		local behind = offset(spot.feet, height, 0.25, 0)
		if first then
			puff(ground, pieces.smoke, behind, height, landAt + 0.04, 1, 0.55, 0.15)
			puff(ground, pieces.smoke, behind, height, landAt + 0.06, 1, -0.45, 0.15)
		else
			puff(ground, pieces.smoke, behind, height, landAt + 0.04, 0.85, 0.45, 0.2)
		end
	end

	-- The close: a small puff slips up from the launcher and the scope blinks once.
	puff(holder, pieces.smoke, face, height, closeAt, MUZZLE_SMOKE, 0.05, 0.3)
	FighterScene.pop(holder, "ScopeOff", chamber, scope, closeAt + 0.1, { from = 0.4, to = 1, time = 0.12, zIndex = 6 })
	FighterScene.after(holder, lastHit, function()
		FighterScene.landAll(scene)
	end)
end

return GrenadeBarrage
