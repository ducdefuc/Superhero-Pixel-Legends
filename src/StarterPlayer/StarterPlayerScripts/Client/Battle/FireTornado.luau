--!strict
-- Flame Hero's Fire Tornado (designed by Codex, batch 7): arms flung up, he springs straight up at
-- home and sparks from his hands feed a spinning coil over his head. At the top of the hop he lets
-- it go: it sails over the team and comes down on the first enemy as a small funnel that opens into
-- the working tornado as its tip touches down. The one tornado makes the whole run, its tip
-- planting at each enemy's feet in turn: it squashes and springs back, a curl of fire wraps the
-- enemy's shins, a flash crosses its ribs and a hot footprint glows under it (that hit). Going on
-- down the line it's towed along the floor; going back to the front it shrinks and lifts high over
-- the line; on the same enemy twice it bounces up and plants again. On the last hit it opens into
-- the full tornado, its crown flaring, and throws a ring of fire across the enemy's footing (the
-- impact). Then its tip pulls up as it squeezes away to nothing and three wisps peel off its crown.
-- Pieces: spark, coil, smallFunnel, funnel, fullFunnel, curl, otherCurl, flash, footprint, ring,
-- wisp.

local TweenService = game:GetService("TweenService")

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

-- His raised hands in his ultimate pose (his widths across, heights up), and where the coil spins
-- over his head.
local HANDS = { Vector2.new(-0.6, 0.72), Vector2.new(0.85, 0.75) }
local COIL = Vector2.new(0.15, 1.18)
-- The hop (hero heights up), its top (the coil's release) and when he's back down.
local HOP = 0.14
local RELEASE_TIME = 0.36
local LAND_TIME = 0.66
-- When the small funnel takes over from the coil on its way down.
local SWAP_TIME = 0.5
-- The six hits; fewer hits use the first slots, the last of them the finisher.
local SLOTS = { 0.66, 0.86, 1.06, 1.3, 1.5, 1.7 }
-- How it moves between enemies (hero heights): the tip skims this high when towed, a lift back to
-- the front goes this high over the straight path, and a second hit on the same enemy bounces
-- this high. Each move starts this long after the hit.
local SKIM = 0.08
local LIFT = 1.2
local REBOUND = 0.42
local LEAVE = 0.08
-- The squash on contact (against its height) and the finisher's flare (against its width).
local SQUASH = 1.04 / 1.54
local FLARE_FROM = 0.8
-- Where a contact shows on the enemy (its heights up).
local SHINS = 0.25
local RIBS = 0.6
-- The finisher's end: the tip pulls up this far as it squeezes away, over this long.
local PULL_UP = 0.65
local VANISH_TIME = 0.43
-- Sizes against the pieces' own.
local FLASH = 0.58 / 0.94

local FireTornado = {}

-- A point on `spot`, `at` its heights across (forward is plus) and up.
local function onSpot(spot: Spot, at: Vector2): UDim2
	return FighterScene.fromFeet(spot.feet, spot.height, at)
end

-- `point` moved `up` hero heights up.
local function raised(point: UDim2, height: number, up: number): UDim2
	return UDim2.fromScale(point.X.Scale, point.Y.Scale - up * height)
end

function FireTornado.play(scene: Scene)
	local pieces = scene.pieces
	local hits = scene.hits
	local count = math.min(#hits, #SLOTS)
	local finish = if count > 0 then SLOTS[count] else LAND_TIME
	local doneTime = finish + 0.12 + VANISH_TIME + 0.1
	local holder = FighterScene.holder(scene.effectLayer, "FireTornado", doneTime + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "FireTornadoFunnel", doneTime + 0.3)
	local height = scene.hero.height
	local home = scene.home()
	local coilAt = raised(scene.onHero(COIL), height, HOP)

	-- The hop: a copy of him in his ultimate pose springs straight up and settles.
	scene.setHidden(true)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	FighterScene.tween(flyer.frame, RELEASE_TIME, { Position = raised(home, height, HOP) })
	FighterScene.tweenLater(
		RELEASE_TIME,
		flyer.frame,
		LAND_TIME - RELEASE_TIME,
		{ Position = home },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
	FighterScene.after(holder, LAND_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	SceneClock.delay(LAND_TIME + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)

	-- A spark from each raised hand rises with him into the coil.
	local spark = pieces.spark
	for _, hand in HANDS do
		local from = scene.onHero(hand)
		if spark then
			FighterScene.after(holder, 0, function()
				local label = FighterScene.image("HandSpark", spark, 5, holder)
				label.Position = from
				FighterScene.grow(label, 0.4, 1, 0.1)
				FighterScene.tween(label, 0.3, { Position = coilAt, Rotation = 200 }, Enum.EasingStyle.Sine)
				FighterScene.tweenLater(0.26, label, 0.06, { ImageTransparency = 1 })
				SceneClock.delay(0.32, label.Destroy, label)
			end)
		end
	end

	-- The coil spins over his head, then sails over the team toward the first enemy.
	local first = if count > 0 then hits[1].spot else nil
	local top = home.Y.Scale - height
	for _, spot in scene.team do
		top = math.min(top, spot.feet.Y.Scale - spot.height)
	end
	local firstFeet = if first then first.feet else home
	local apex = UDim2.fromScale((coilAt.X.Scale + firstFeet.X.Scale) / 2, top - 0.35 * height)
	local coil = pieces.coil
	if coil then
		FighterScene.after(holder, 0.1, function()
			local label = FighterScene.image("Coil", coil, 4, holder)
			label.Position = coilAt
			FighterScene.grow(label, 0.3, 1, 0.2, Enum.EasingStyle.Back)
			FighterScene.tween(label, SWAP_TIME - 0.1, { Rotation = -720 }, Enum.EasingStyle.Linear)
			FighterScene.tweenLater(RELEASE_TIME - 0.1, label, SWAP_TIME - RELEASE_TIME, { Position = apex })
			FighterScene.tweenLater(SWAP_TIME - 0.14, label, 0.04, { ImageTransparency = 1 })
			SceneClock.delay(SWAP_TIME - 0.1, label.Destroy, label)
		end)
	end
	if first == nil then
		return
	end

	-- The tornado, anchored at its tip, behind the enemies.
	local funnel = Instance.new("ImageLabel")
	funnel.Name = "Funnel"
	funnel.BackgroundTransparency = 1
	funnel.ResampleMode = BattleLayout.resampleMode()
	funnel.AnchorPoint = Vector2.new(0.5, 1)
	funnel.ZIndex = 2
	funnel.Visible = false
	funnel.Parent = ground
	local shown: Piece? = nil
	local function wear(piece: Piece?)
		if piece then
			shown = piece
			funnel.Image = piece.image
			funnel.Size = piece.size
		end
	end
	local function sized(xShare: number, yShare: number): UDim2
		local piece = shown
		if piece == nil then
			return funnel.Size
		end
		return UDim2.fromScale(piece.size.X.Scale * xShare, piece.size.Y.Scale * yShare)
	end
	-- It sways a little as it spins.
	local sway = TweenService:Create(
		funnel,
		SceneClock.tweenInfo(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Rotation = 4 }
	)
	funnel.Rotation = -4
	FighterScene.after(ground, SWAP_TIME, function()
		wear(pieces.smallFunnel)
		funnel.Position = apex
		funnel.Visible = true
		sway:Play()
		FighterScene.tween(
			funnel,
			SLOTS[1] - SWAP_TIME,
			{ Position = first.feet },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
	end)

	for k = 1, count do
		local hit = hits[k]
		local spot = hit.spot
		local at = SLOTS[k]
		local last = k == count
		FighterScene.after(ground, at, function()
			funnel.Position = spot.feet
			if last then
				-- The finisher: the full tornado, its crown flaring open.
				wear(pieces.fullFunnel)
				funnel.Size = sized(FLARE_FROM, 1)
				FighterScene.tween(funnel, 0.08, { Size = sized(1, 1) })
			else
				wear(pieces.funnel)
				funnel.Size = sized(1, SQUASH)
				FighterScene.tween(funnel, 0.12, { Size = sized(1, 1) }, Enum.EasingStyle.Back)
			end
		end)
		FighterScene.after(holder, at, function()
			hit.land()
			if last then
				scene.impact(spot.center)
			end
		end)
		local curl = if k % 2 == 1 then pieces.curl else pieces.otherCurl
		FighterScene.pop(holder, "Curl", curl, onSpot(spot, Vector2.new(0, SHINS)), at, {
			from = 0.5,
			to = 1,
			time = 0.3,
			zIndex = 4,
			rotation = if k % 2 == 1 then -8 else 8,
		})
		local flash = if last then 1 else FLASH
		FighterScene.pop(holder, "Flash", pieces.flash, onSpot(spot, Vector2.new(0, RIBS)), at, {
			from = flash * 0.3,
			to = flash,
			time = if last then 0.4 else 0.25,
			zIndex = 4,
		})
		if not last then
			local footprint = pieces.footprint
			if footprint then
				FighterScene.after(ground, at, function()
					local label = FighterScene.image("Footprint", footprint, 1, ground)
					label.Position = onSpot(spot, Vector2.new(0, 0.02))
					label.ImageTransparency = 0.1
					FighterScene.fade(label, 0.22, 0)
					SceneClock.delay(0.22, label.Destroy, label)
				end)
			end
		else
			local ring = pieces.ring
			if ring then
				FighterScene.after(ground, at, function()
					local label = FighterScene.image("Ring", ring, 1, ground)
					label.Position = onSpot(spot, Vector2.new(0, 0.02))
					FighterScene.grow(label, 0.3, 1, 0.3)
					FighterScene.tweenLater(0.25, label, 0.3, { ImageTransparency = 1 })
					SceneClock.delay(0.55, label.Destroy, label)
				end)
			end
		end

		-- On to the next enemy.
		if not last then
			local nextSpot = hits[k + 1].spot
			local leave = at + LEAVE
			local travel = SLOTS[k + 1] - leave
			FighterScene.after(ground, leave, function()
				if nextSpot == spot then
					-- The same enemy again: it bounces up and plants again.
					FighterScene.tween(funnel, travel / 2, { Position = raised(spot.feet, height, REBOUND) })
					FighterScene.tweenLater(travel / 2, funnel, travel / 2, {
						Position = spot.feet,
					}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				elseif nextSpot.feet.X.Scale < spot.feet.X.Scale then
					-- Back to the front: small, lifted high over the line.
					wear(pieces.smallFunnel)
					local middle = FighterScene.lerp(spot.feet, nextSpot.feet, 0.5)
					FighterScene.tween(funnel, travel / 2, { Position = raised(middle, height, LIFT) })
					FighterScene.tweenLater(travel / 2, funnel, travel / 2, {
						Position = nextSpot.feet,
					}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				else
					-- On down the line: towed along, its tip just off the floor.
					FighterScene.tween(funnel, travel, {
						Position = raised(nextSpot.feet, height, SKIM),
					}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
				end
			end)
		end
	end

	-- The end: the tip pulls up as the tornado squeezes away, and wisps peel off its crown.
	local lastSpot = hits[count].spot
	local vanishAt = finish + 0.12
	FighterScene.after(ground, vanishAt, function()
		FighterScene.tween(funnel, VANISH_TIME, {
			Position = raised(lastSpot.feet, height, PULL_UP),
			Size = sized(0, 1),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		SceneClock.delay(VANISH_TIME, function()
			sway:Cancel()
			funnel:Destroy()
		end)
	end)
	local wisp = pieces.wisp
	if wisp then
		for n, across in { -0.4, 0.05, 0.45 } do
			FighterScene.after(holder, vanishAt + (n - 1) * 0.06, function()
				local crown = onSpot(lastSpot, Vector2.new(across, 2.0))
				local label = FighterScene.image("Wisp", wisp, 4, holder)
				label.Position = crown
				FighterScene.tween(label, 0.4, {
					Position = raised(crown, height, 0.4),
					ImageTransparency = 1,
				}, Enum.EasingStyle.Sine)
				SceneClock.delay(0.4, label.Destroy, label)
			end)
		end
	end
	-- Anything over the six slots shows with the finisher.
	FighterScene.after(holder, finish, function()
		FighterScene.landAll(scene)
	end)
end

return FireTornado
