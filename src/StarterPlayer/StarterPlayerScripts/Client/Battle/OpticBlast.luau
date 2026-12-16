--!strict
-- Laser Eye's Optic Blast (designed by Codex, batch 8): braced, hand at his visor, a glint runs from
-- his hand to the lens and a red ring tightens onto it as the ruby light squeezes to a slit. Then
-- the slit opens and fires one length of beam, with a tail, a white core and an arrow head, that
-- shears off the visor (rocking him back) and drives through the line like a piston. As its head
-- passes each enemy, front to back, that enemy is hit: the beam pinches thin and opens
-- again, ripples run off the contact, a hollow red ring opens behind it and red light flicks across
-- the floor under it. The last contact pops a white star (the impact). The beam runs on a little,
-- draws its tail in and pinches out; the slit at his visor closes into a glint.
-- Pieces: glint, lensRing, ruby, tail, core, tip, ripple1, ripple2, ripple3, aperture, star,
-- reflection.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

local ASPECT = BattleLayout.ASPECT

-- His visor and the hand at it in his ultimate pose (his widths across, heights up).
local LENS = Vector2.new(-0.2, 0.68)
local VISOR_FRONT = Vector2.new(0, 0.68)
local HAND = Vector2.new(-0.6, 0.62)
-- The beam's parts' lengths and the whole beam's (hero heights); the parts overlap by SEAM.
local TAIL = 0.36
local CORE = 0.82
local TIP = 0.46
local SEAM = 0.02
local LENGTH = TAIL + CORE + TIP - 2 * SEAM
-- The tail and core are this much thinner than the head (their pieces against the tip's).
local BODY = 0.28 / 0.33
-- It fires at RELEASE_TIME and is fully out of the visor GROWN later; its head reaches the first
-- enemy at FIRST_HIT and each next one HIT_GAP later, then runs on RUN_ON (hero heights) past the
-- last over RUN_TIME.
local RELEASE_TIME = 0.36
local GROWN = 0.1
local FIRST_HIT = 0.68
local HIT_GAP = 0.12
local RUN_ON = 0.45
local RUN_TIME = 0.2
-- It stays behind the team until this, then goes over everyone.
local OVER_AT = 0.56
-- At each contact the beam pinches to this of its thickness and opens again.
local PINCH = 0.18 / 0.28
-- His rock back as it fires (degrees).
local ROCK = -4
-- The ring and slit at the lens against their pieces' own sizes.
local RING_SMALL = 0.27 / 0.62
local SLIT = Vector2.new(1, 0.3)
local FINISH_APERTURE = 1.18 / 0.82
local REFLECTION_FLAT = 0.75

local OpticBlast = {}

local function onSpot(spot: Spot, at: Vector2): UDim2
	return FighterScene.fromFeet(spot.feet, spot.height, at)
end

-- The beam: a frame anchored at its head, with the tail, core and head side by side in it.
local function makeBeam(pieces: { [string]: Piece }, parent: Instance): Frame?
	local tail, core, tip = pieces.tail, pieces.core, pieces.tip
	if tail == nil or core == nil or tip == nil then
		return nil
	end
	local frame = Instance.new("Frame")
	frame.Name = "Beam"
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(1, 0.5)
	frame.Size = UDim2.fromScale(0, tip.size.Y.Scale)
	frame.ZIndex = 3
	frame.Parent = parent
	local parts = { { tail, 0, TAIL, BODY }, { core, TAIL - SEAM, CORE, BODY }, { tip, LENGTH - TIP, TIP, 1 } }
	for k, part in parts do
		local piece: Piece, from: number, long: number, thick: number = part[1], part[2], part[3], part[4]
		local label = FighterScene.image(`Part{k}`, piece, k, frame)
		label.AnchorPoint = Vector2.new(0, 0.5)
		label.Position = UDim2.fromScale(from / LENGTH, 0.5)
		label.Size = UDim2.fromScale(long / LENGTH, thick)
		label.ScaleType = Enum.ScaleType.Stretch
	end
	return frame
end

function OpticBlast.play(scene: Scene)
	local pieces = scene.pieces
	local height = scene.hero.height
	local home = scene.home()
	local lens = scene.onHero(LENS)
	local visor = scene.onHero(VISOR_FRONT)
	local hand = scene.onHero(HAND)

	local order = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a, b)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local count = #order
	local lastHit = FIRST_HIT + math.max(0, count - 1) * HIT_GAP
	local closeAt = math.max(1.46, lastHit + RUN_TIME + 0.02)
	local doneTime = closeAt + 0.28
	local holder = FighterScene.holder(scene.effectLayer, "OpticBlast", doneTime + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "OpticBlastFloor", doneTime + 0.3)

	-- Him, braced: rocked back as the beam leaves the visor, settled again soon after.
	scene.setHidden(true)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	local frame = flyer.frame
	FighterScene.after(holder, RELEASE_TIME, function()
		FighterScene.tween(frame, 0.05, { Rotation = ROCK })
		FighterScene.tweenLater(0.05, frame, 0.13, { Rotation = 0 }, Enum.EasingStyle.Sine)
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

	-- The switch: a glint from his hand to the lens, the ring tightening onto it, the ruby light
	-- squeezing to a slit that stays lit until it closes into a glint at the end.
	local glint = pieces.glint
	if glint then
		FighterScene.after(holder, 0.04, function()
			local label = FighterScene.image("Switch", glint, 6, holder)
			label.Position = hand
			FighterScene.tween(label, 0.2, { Position = lens }, Enum.EasingStyle.Sine)
			FighterScene.tweenLater(0.18, label, 0.04, { ImageTransparency = 1 })
			SceneClock.delay(0.22, label.Destroy, label)
		end)
	end
	local ring = pieces.lensRing
	if ring then
		FighterScene.after(holder, 0.08, function()
			local label = FighterScene.image("LensRing", ring, 5, holder)
			label.Position = lens
			label.ImageTransparency = 0.1
			FighterScene.tween(label, 0.28, {
				Size = UDim2.fromScale(ring.size.X.Scale * RING_SMALL, ring.size.Y.Scale * RING_SMALL),
				Rotation = 90,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FighterScene.tweenLater(0.28, label, 0.06, { ImageTransparency = 1 })
			SceneClock.delay(0.34, label.Destroy, label)
		end)
	end
	local ruby = pieces.ruby
	if ruby then
		FighterScene.after(holder, 0.12, function()
			local label = FighterScene.image("Ruby", ruby, 6, holder)
			label.Position = lens
			label.ScaleType = Enum.ScaleType.Stretch
			label.Size = UDim2.fromScale(ruby.size.X.Scale * 0.5, ruby.size.Y.Scale * 0.5)
			local slit = UDim2.fromScale(ruby.size.X.Scale * SLIT.X, ruby.size.Y.Scale * SLIT.Y)
			FighterScene.tween(label, 0.2, { Size = slit }, Enum.EasingStyle.Quad)
			-- It flares open as the beam fires, then falls back to the slit.
			FighterScene.tweenLater(RELEASE_TIME - 0.12, label, 0.04, {
				Size = UDim2.fromScale(ruby.size.X.Scale * 1.2, ruby.size.Y.Scale * 0.7),
			})
			FighterScene.tweenLater(RELEASE_TIME - 0.08, label, 0.12, { Size = slit })
			FighterScene.tweenLater(closeAt - 0.12, label, 0.2, {
				Size = UDim2.fromScale(0, ruby.size.Y.Scale * SLIT.Y),
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			SceneClock.delay(closeAt + 0.08 - 0.12, label.Destroy, label)
		end)
	end
	FighterScene.pop(
		holder,
		"Close",
		pieces.glint,
		lens,
		closeAt + 0.06,
		{ from = 0.4, to = 1.1, time = 0.22, zIndex = 6 }
	)
	if count == 0 then
		return
	end

	-- The beam's line: straight from his visor toward the enemies' middles (on average), so its head
	-- passes each enemy, front to back, at its hit, and runs on past the last.
	local length = LENGTH * height / ASPECT
	local middle = 0
	for _, index in order do
		middle += scene.targets[index].center.Y.Scale
	end
	middle /= count
	local last = scene.targets[order[count]]
	local finish = UDim2.fromScale(last.center.X.Scale + RUN_ON * height / ASPECT, middle)
	local function onLine(x: number): UDim2
		local share = (x - visor.X.Scale) / math.max(1e-3, finish.X.Scale - visor.X.Scale)
		return UDim2.fromScale(x, visor.Y.Scale + (finish.Y.Scale - visor.Y.Scale) * share)
	end
	-- It comes fully out of the visor unless the front enemy is nearer than its length.
	local firstX = scene.targets[order[1]].center.X.Scale
	local out = math.max(0, math.min(length, firstX - visor.X.Scale))
	local points = { visor, onLine(visor.X.Scale + out) }
	local times = { RELEASE_TIME, RELEASE_TIME + GROWN * out / length }
	local contacts = {}
	for rank, index in order do
		contacts[index] = onLine(scene.targets[index].center.X.Scale)
		table.insert(points, contacts[index])
		table.insert(times, FIRST_HIT + (rank - 1) * HIT_GAP)
	end
	table.insert(points, finish)
	table.insert(times, lastHit + RUN_TIME)
	local tipPiece = pieces.tip
	FighterScene.after(ground, RELEASE_TIME, function()
		local beam = makeBeam(pieces, ground)
		if beam == nil or tipPiece == nil then
			return
		end
		local thick = tipPiece.size.Y.Scale
		local full = UDim2.fromScale(length, thick)
		beam.Position = visor
		beam.Rotation = FighterScene.angle(holder, visor, finish)
		-- It grows out of the visor, its tail staying at the lens, and is all out by the first enemy.
		FighterScene.tween(beam, times[2] - times[1], {
			Size = UDim2.fromScale(out, thick),
			Position = points[2],
		}, Enum.EasingStyle.Linear)
		for leg = 2, #points - 1 do
			SceneClock.delay(times[leg] - RELEASE_TIME, function()
				if beam.Parent then
					local goal: { [string]: any } = { Position = points[leg + 1] }
					if leg == 2 then
						goal.Size = full
					end
					FighterScene.tween(beam, times[leg + 1] - times[leg], goal, Enum.EasingStyle.Linear)
				end
			end)
		end
		SceneClock.delay(OVER_AT - RELEASE_TIME, function()
			if beam.Parent and holder.Parent then
				beam.Parent = holder
			end
		end)
		-- It pinches at each contact and opens again.
		for rank = 1, count do
			local at = FIRST_HIT + (rank - 1) * HIT_GAP
			SceneClock.delay(at - RELEASE_TIME, function()
				if beam.Parent then
					FighterScene.tween(beam, 0.035, { Size = UDim2.fromScale(length, thick * PINCH) })
					FighterScene.tweenLater(0.035, beam, 0.055, { Size = full }, Enum.EasingStyle.Back)
				end
			end)
		end
		-- Past the last it draws its tail in and pinches out to a point.
		local tipLength = TIP / LENGTH * length
		FighterScene.tweenLater(lastHit + 0.1 - RELEASE_TIME, beam, RUN_TIME - 0.1, {
			Size = UDim2.fromScale(tipLength, thick * 0.7),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FighterScene.tweenLater(lastHit + RUN_TIME - RELEASE_TIME, beam, 0.08, {
			Size = UDim2.fromScale(tipLength * 0.3, 0),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		SceneClock.delay(lastHit + RUN_TIME + 0.08 - RELEASE_TIME, beam.Destroy, beam)
	end)

	-- Each contact: the hit, ripples off it, a hollow ring opening behind and light across the floor.
	for rank, index in order do
		local spot = scene.targets[index]
		local contact = contacts[index]
		local hitAt = FIRST_HIT + (rank - 1) * HIT_GAP
		local finisher = rank == count
		FighterScene.after(holder, hitAt, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if finisher then
				scene.impact(contact)
				FighterScene.landAll(scene)
			end
		end)
		for k, name in { "ripple1", "ripple2", "ripple3" } do
			local ripple = pieces[name]
			local at = hitAt + (k - 1) * 0.04
			if ripple then
				FighterScene.after(holder, at, function()
					local label = FighterScene.image("Ripple", ripple, 5, holder)
					label.Position = contact + UDim2.fromScale((k - 1) * 0.12 * height / ASPECT, 0)
					label.ImageTransparency = 0.05
					FighterScene.tweenLater(0.04, label, 0.04, { ImageTransparency = 1 })
					SceneClock.delay(0.08, label.Destroy, label)
				end)
			end
		end
		local aperture = pieces.aperture
		if aperture then
			FighterScene.after(holder, hitAt, function()
				local size = if finisher then FINISH_APERTURE else 1
				local label = FighterScene.image("Aperture", aperture, 4, holder)
				label.Position = contact
				label.ImageTransparency = 0.1
				label.Size = UDim2.fromScale(aperture.size.X.Scale * size * 0.3, aperture.size.Y.Scale * size * 0.3)
				FighterScene.tween(label, 0.3, {
					Size = UDim2.fromScale(aperture.size.X.Scale * size, aperture.size.Y.Scale * size),
					Rotation = 20,
				}, Enum.EasingStyle.Quad)
				FighterScene.tweenLater(0.15, label, 0.25, { ImageTransparency = 1 })
				SceneClock.delay(0.4, label.Destroy, label)
			end)
		end
		local reflection = pieces.reflection
		if reflection then
			FighterScene.after(ground, hitAt, function()
				local label = FighterScene.image("Reflection", reflection, 1, ground)
				label.Position = onSpot(spot, Vector2.new(0.1, 0.02))
				label.ScaleType = Enum.ScaleType.Stretch
				label.ImageTransparency = 0.2
				label.Size = UDim2.fromScale(reflection.size.X.Scale * 0.4, reflection.size.Y.Scale * REFLECTION_FLAT)
				FighterScene.tween(label, 0.1, {
					Size = UDim2.fromScale(reflection.size.X.Scale, reflection.size.Y.Scale * REFLECTION_FLAT),
				})
				FighterScene.tweenLater(0.08, label, 0.18, { ImageTransparency = 1 })
				SceneClock.delay(0.26, label.Destroy, label)
			end)
		end
		if finisher then
			FighterScene.pop(
				holder,
				"Star",
				pieces.star,
				contact,
				hitAt,
				{ from = 0.4, to = 1, time = 0.4, zIndex = 6 }
			)
		end
	end
end

return OpticBlast
