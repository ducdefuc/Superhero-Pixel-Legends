--!strict
-- Red Witch's Chaos Hex: chaos energy swirls around her outstretched hand (her ultimate pose)
-- and she flings a bolt of it up into the sky over the enemies. A red sigil flares there and a huge
-- crimson portal tears open behind them, spinning, while the whole sky darkens red. Red lightning
-- lashes out of the portal into every enemy on the screen, one after another: magic erupts under each one, a hex
-- ring glows under it and chaos swirls hold it in place (each a hit and its stun; BattleView draws
-- the swirl over each stunned enemy while the stun lasts). Then the portal collapses into a point
-- of light. She stays in her place. Pieces: swirl, fireball, sigil, portal, star, bolt, burst,
-- eruption, mark, stuck (the swirl over stunned enemies).

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot

-- Her outstretched hand in her ultimate pose, in her heights from her feet.
local HAND = Vector2.new(0.485, 0.745)
local CHARGE_TIME = 0.21
local FLING_TIME = 0.21
-- The portal's middle: this many hero heights over the enemies' feet, and no higher on the canvas
-- than SKY_TOP.
local PORTAL_RISE = 2.4
local SKY_TOP = 0.36
local OPEN_TIME = 0.35
-- How dark the sky goes while it's open (0 is black).
local VEIL_TRANSPARENCY = 0.45
local VEIL_COLOR = Color3.fromRGB(14, 15, 23)
-- The first bolt strikes this long after it opens, then the rest within the one-second hold.
local FIRST_BOLT = 0.235
local BOLT_GAP = 0.065
local BOLT_THICKNESS = 0.6
-- The portal closes this long after the last bolt.
local CLOSE_DELAY = 0.75
local CLOSE_TIME = 0.3
local POSE_TIME = 1.6

local ChaosPortal = {}

-- A bolt of red lightning from `from` to `to` that flickers twice and fades.
local function lightning(holder: Frame, scene: Scene, from: UDim2, to: UDim2)
	local bolt = scene.pieces.bolt
	if bolt == nil then
		return
	end
	-- The redrawn bolt runs down the image.
	local line = FighterScene.image("Bolt", bolt, 3, holder)
	line.Position = FighterScene.lerp(from, to, 0.5)
	line.Size =
		UDim2.fromScale(bolt.size.X.Scale * BOLT_THICKNESS, FighterScene.length(holder, from, to) * BattleLayout.ASPECT)
	line.Rotation = FighterScene.angle(holder, from, to) - 90
	SceneClock.delay(0.05, function()
		line.Visible = false
	end)
	SceneClock.delay(0.08, function()
		line.Visible = true
	end)
	FighterScene.fade(line, 0.15, 0.12)
	SceneClock.delay(0.3, line.Destroy, line)
end

function ChaosPortal.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ChaosPortal", 3)
	local ground = FighterScene.holder(scene.groundLayer, "ChaosPortalSky", 3)
	local height = scene.hero.height
	local random = Random.new()
	scene.holdPose(POSE_TIME)

	local hand = FighterScene.fromFeet(scene.hero.feet, height, HAND)
	local below = FighterScene.middleFeet(scene)
	local portal = UDim2.fromScale(below.X.Scale, math.max(SKY_TOP, below.Y.Scale - height * PORTAL_RISE))
	local opened = CHARGE_TIME + FLING_TIME
	-- Front to back.
	local order: { number } = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a: number, b: number)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local gap = math.min(BOLT_GAP, 0.25 / math.max(1, #order - 1))
	local closing = opened + FIRST_BOLT + gap * math.max(#order - 1, 0) + CLOSE_DELAY

	-- Chaos swirls around her hand, and she flings it up into the sky.
	FighterScene.pop(
		holder,
		"LeftStar",
		pieces.star,
		FighterScene.fromFeet(scene.hero.feet, height, Vector2.new(-0.21, 0.715)),
		0,
		{ from = 0.2, to = 0.9, time = 0.46, zIndex = 5 }
	)
	local swirl = pieces.swirl
	if swirl then
		local spin = FighterScene.image("Swirl", swirl, 4, holder)
		spin.Position = hand
		FighterScene.grow(spin, 0.2, 1.1, CHARGE_TIME, Enum.EasingStyle.Back)
		FighterScene.tween(spin, CHARGE_TIME + 0.2, { Rotation = -540 }, Enum.EasingStyle.Linear)
		FighterScene.fade(spin, 0.2, CHARGE_TIME)
	end
	FighterScene.pop(
		holder,
		"HandStar",
		pieces.star,
		hand,
		CHARGE_TIME - 0.05,
		{ from = 0.3, to = 1.2, time = 0.25, zIndex = 5 }
	)
	FighterScene.throw(holder, "Fireball", pieces.fireball, hand, portal, FLING_TIME, CHARGE_TIME, function() end)

	-- The sky darkens red while it's open.
	FighterScene.after(ground, opened, function()
		local veil = FighterScene.shade(ground, VEIL_COLOR)
		veil.Name = "Veil"
		FighterScene.tween(veil, 0.2, { BackgroundTransparency = VEIL_TRANSPARENCY })
		FighterScene.tweenLater(closing - opened, veil, 0.4, { BackgroundTransparency = 1 })
	end)

	-- The sigil flares and the portal tears open behind the enemies, spinning.
	local sigil = pieces.sigil
	if sigil then
		FighterScene.after(ground, opened, function()
			local circle = FighterScene.image("Sigil", sigil, 2, ground)
			circle.Position = portal
			FighterScene.grow(circle, 0.2, 1.35, 0.3, Enum.EasingStyle.Back)
			FighterScene.tween(circle, closing - opened + CLOSE_TIME, { Rotation = 120 }, Enum.EasingStyle.Linear)
			FighterScene.fade(circle, 0.3, closing - opened)
		end)
	end
	FighterScene.pop(holder, "Flash", pieces.burst, portal, opened, { from = 0.4, to = 2, time = 0.3, zIndex = 5 })
	local portalPiece = pieces.portal
	if portalPiece then
		FighterScene.after(ground, opened + 0.05, function()
			local vortex = FighterScene.image("Portal", portalPiece, 3, ground)
			vortex.Position = portal
			local size = FighterScene.grow(vortex, 0.05, 1, OPEN_TIME, Enum.EasingStyle.Back)
			FighterScene.tween(vortex, closing - opened + CLOSE_TIME, { Rotation = -400 }, Enum.EasingStyle.Linear)
			-- It throbs while it's open, then collapses.
			FighterScene.tweenLater(OPEN_TIME, size, 0.2, { Scale = 0.94 }, Enum.EasingStyle.Sine)
			FighterScene.tweenLater(OPEN_TIME + 0.2, size, 0.2, { Scale = 1.03 }, Enum.EasingStyle.Sine)
			local close = closing - opened - 0.05
			FighterScene.tweenLater(
				close,
				size,
				CLOSE_TIME,
				{ Scale = 0 },
				Enum.EasingStyle.Back,
				Enum.EasingDirection.In
			)
			SceneClock.delay(close + CLOSE_TIME, vortex.Destroy, vortex)
		end)
	end

	-- Lightning out of the portal into every enemy.
	for number, index in order do
		local spot: Spot = scene.targets[index]
		local at = opened + FIRST_BOLT + gap * (number - 1)
		local from = portal + UDim2.fromScale(random:NextNumber(-0.03, 0.03), random:NextNumber(0, height * 0.6))
		FighterScene.after(holder, at, function()
			lightning(holder, scene, from, spot.center)
			if number == 1 then
				scene.impact(spot.center)
			end
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
		end)
		FighterScene.pop(
			holder,
			"Burst",
			pieces.burst,
			spot.center,
			at,
			{ from = 0.3, to = 1.2, time = 0.45, zIndex = 4 }
		)
		FighterScene.rise(
			holder,
			"HexEruption",
			pieces.eruption,
			spot.feet,
			at - 0.09,
			{ rise = 0.14, hold = 0.12, sink = 0.3 },
			3
		)
		FighterScene.pop(ground, "Mark", pieces.mark, spot.feet, at - 0.14, { from = 0.3, to = 1.2, time = 0.9 })
	end

	-- It collapses into a point of light.
	FighterScene.pop(
		holder,
		"Close",
		pieces.star,
		portal,
		closing + CLOSE_TIME - 0.05,
		{ from = 0.3, to = 2.2, time = 0.4, zIndex = 5 }
	)
end

return ChaosPortal
