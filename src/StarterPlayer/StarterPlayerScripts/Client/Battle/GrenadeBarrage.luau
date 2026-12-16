--!strict
-- Rocket Vermin's Grenade Barrage (designed by Codex, batch 9; the owner's tweak, 2026-12-13: the
-- grenades scatter from the launcher at once): braced in his wide crouch, he blinks the scope and
-- lights the launcher's four chambers one by one. The launcher fires one quad flash and the crouch
-- squashes down with the kick, and the grenades fan out of it straight away, one blue grenade per
-- enemy, each lobbed in its own spinning arc over the heads and down into its enemy's ribs. Front
-- to back, each one airbursts at rib height (that enemy's hit), a flat blue pressure ring spreads
-- under it and smoke rolls away behind it. The front one is the heavy airburst with two puffs
-- rolling apart, and the impact. Then a small puff slips up from the launcher, the scope blinks and
-- he eases up.
-- Pieces: chamber, quadFlash, core (the grenade), airburst, heavyAirburst, pressureRing, smoke.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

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
-- The grenades leave the launcher LAUNCH_GAP apart from FIRE_TIME, front enemy's first, and their
-- arcs clear the highest head by OVER_HEADS (hero heights), turning SPIN degrees on the way.
local LAUNCH_GAP = 0.04
local OVER_HEADS = 0.3
local SPIN = 540
-- The hits: the front enemy's at FIRST_HIT, then HIT_GAP apart, as each grenade reaches a point
-- RIBS up its enemy (hero heights).
local FIRST_HIT = 0.8
local HIT_GAP = 0.1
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

-- A grenade lobbed from `from` to `to` after `delay`, its picture rising `rise` canvas heights over
-- the straight line by halfway (up fast, then down faster and faster) and spinning as it goes.
local function lob(holder: Frame, piece: Piece?, from: UDim2, to: UDim2, rise: number, delay: number, duration: number)
	if piece == nil then
		return
	end
	FighterScene.after(holder, delay, function()
		-- The frame moves across; the picture inside it goes up and down.
		local frame = Instance.new("Frame")
		frame.Name = "Grenade"
		frame.BackgroundTransparency = 1
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Size = scaled(piece, GRENADE)
		frame.Position = from
		frame.ZIndex = 5
		frame.Parent = holder
		local art = FighterScene.image("Art", piece, 5, frame)
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.Size = UDim2.fromScale(1, 1)
		FighterScene.grow(art, 0.4, 1, 0.08)
		FighterScene.tween(frame, duration, { Position = to }, Enum.EasingStyle.Linear)
		local half = duration / 2
		local up = UDim2.fromScale(0.5, 0.5 - rise / frame.Size.Y.Scale)
		FighterScene.tween(art, half, { Position = up })
		FighterScene.tweenLater(
			half,
			art,
			half,
			{ Position = UDim2.fromScale(0.5, 0.5) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		FighterScene.tween(art, duration, { Rotation = SPIN }, Enum.EasingStyle.Linear)
		SceneClock.delay(duration, frame.Destroy, frame)
	end)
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
		SceneClock.delay(0.38, label.Destroy, label)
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
	SceneClock.delay(doneTime + 0.05, function()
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
				SceneClock.delay(FIRE_TIME - lightAt + 0.02, label.Destroy, label)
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

	-- The highest head on the screen, for the arcs to clear.
	local top = home.Y.Scale - height
	for _, spot in scene.team do
		top = math.min(top, spot.feet.Y.Scale - spot.height)
	end
	for _, spot in scene.targets do
		top = math.min(top, spot.feet.Y.Scale - spot.height)
	end
	local apex = top - OVER_HEADS * height

	-- One grenade per enemy fans out of the launcher with the flash, lobbed over the heads into its
	-- ribs, and airbursts there.
	local ring = pieces.pressureRing
	for rank, index in order do
		local spot: Spot = scene.targets[index]
		local first = rank == 1
		local landAt = FIRST_HIT + (rank - 1) * HIT_GAP
		local launch = FIRE_TIME + (rank - 1) * LAUNCH_GAP
		local ribs = offset(spot.feet, height, 0, RIBS)
		local midway = (face.Y.Scale + ribs.Y.Scale) / 2
		lob(holder, pieces.core, face, ribs, math.max(0, midway - apex), launch, landAt - launch)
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
				SceneClock.delay(0.3, label.Destroy, label)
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
