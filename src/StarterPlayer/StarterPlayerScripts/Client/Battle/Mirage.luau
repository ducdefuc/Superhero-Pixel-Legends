--!strict
-- Deceptive God's Trickster's Mirage (designed by Codex, batch 5): a green rift spins up on his
-- staff gem and slides across to his open palm with a wink. His palm opens it wide and a green veil
-- sweeps along the team from back to front, its reflection skimming the floor just behind. The veil
-- breaks into curls and a faint copy of every living hero slides out from behind them (BattleView
-- keeps the copies there while the mirage lasts; an enemy attack that hits one misses). Each copy
-- winks at its shoulder and the diamond flashes (the impact), then narrows edge-on and vanishes.
-- No damage. Pieces: diamond, veil, wink.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot

local ASPECT = BattleLayout.ASPECT

local CATCH_TIME = 0.36
local SWEEP_TIME = 0.5
local REFLECTION_LAG = 0.09
-- The copies slide out, and the mirage is up (the impact).
local COPIES_TIME = 0.86
local ACTIVE_TIME = 0.96
local VANISH_TIME = 1.3
local POSE_TIME = 1.4
-- The staff gem and his open palm in his ultimate pose (his heights across and up).
local GEM = Vector2.new(-0.2, 0.73)
local PALM = Vector2.new(0.45, 0.5)
-- Sizes in his heights: the diamond on the gem (its open width is its piece size), the veil's
-- sweep, its floor reflection and its curls.
local DIAMOND_SMALL = 0.32
local DIAMOND_OPEN = 1.35
local VEIL = Vector2.new(2.3, 0.44)
local REFLECTION = Vector2.new(2.3, 0.16)
local CURL = Vector2.new(0.68, 0.2)
-- The veil sweeps at the heroes' shoulders; the copies wink at theirs, out in front.
local SHOULDERS = 0.75
local COPY_SHOULDER = Vector2.new(0.55, 0.8)

local Mirage = {}
Mirage.noHits = true

function Mirage.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "Mirage", 2.4)
	local ground = FighterScene.holder(scene.groundLayer, "MirageVeil", 2.4)
	local height = scene.hero.height
	local function heights(size: Vector2): UDim2
		return UDim2.fromScale(size.X * height / ASPECT, size.Y * height)
	end
	local function fromFeet(spot: Spot, at: Vector2): UDim2
		return FighterScene.fromFeet(spot.feet, height, at)
	end
	scene.holdPose(POSE_TIME)
	local gem = fromFeet(scene.hero, GEM)
	local palm = fromFeet(scene.hero, PALM)
	local team = FighterScene.living(scene)

	-- The diamond: spins up on the gem, slides edge-on to his palm, opens wide there, flashes when
	-- the mirage takes, and narrows away.
	local diamond = pieces.diamond
	if diamond then
		local label = FighterScene.image("Diamond", diamond, 4, holder)
		local open = diamond.size
		local small = DIAMOND_SMALL / DIAMOND_OPEN
		label.Position = gem
		label.Size = UDim2.fromScale(0, open.Y.Scale * small)
		FighterScene.tween(label, CATCH_TIME * 0.4, {
			Size = UDim2.fromScale(open.X.Scale * small, open.Y.Scale * small),
			Rotation = 180,
		})
		FighterScene.tweenLater(CATCH_TIME * 0.4, label, CATCH_TIME * 0.6, {
			Position = palm,
			Size = UDim2.fromScale(open.X.Scale * small * 0.25, open.Y.Scale * small),
			Rotation = 360,
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		FighterScene.tweenLater(CATCH_TIME, label, SWEEP_TIME, { Size = open, Rotation = 360 }, Enum.EasingStyle.Back)
		FighterScene.after(holder, ACTIVE_TIME, function()
			local flash = FighterScene.image("Flash", diamond, 5, holder)
			flash.Position = palm
			FighterScene.grow(flash, 1, 1.4, 0.2)
			FighterScene.fade(flash, 0.2, 0)
			SceneClock.delay(0.2, flash.Destroy, flash)
		end)
		FighterScene.tweenLater(ACTIVE_TIME + 0.1, label, VANISH_TIME - ACTIVE_TIME, {
			Size = UDim2.fromScale(0, open.Y.Scale * 0.8),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		SceneClock.delay(VANISH_TIME + 0.15, label.Destroy, label)
	end
	FighterScene.pop(holder, "Wink", pieces.wink, palm, CATCH_TIME, { from = 0.3, to = 1.3, time = 0.3, zIndex = 5 })

	-- The veil: along the team from back to front at their shoulders, its reflection on the floor.
	local backX, frontX, feetY = math.huge, -math.huge, 0
	for _, spot in team do
		backX = math.min(backX, spot.feet.X.Scale)
		frontX = math.max(frontX, spot.feet.X.Scale)
		feetY += spot.feet.Y.Scale
	end
	feetY /= #team
	local veil = pieces.veil
	local function sweep(layer: Frame, size: Vector2, y: number, delay: number)
		if veil == nil then
			return
		end
		FighterScene.after(layer, delay, function()
			local ribbon = FighterScene.image("Veil", veil, 3, layer)
			ribbon.Size = heights(size)
			local margin = ribbon.Size.X.Scale * 0.3
			ribbon.Position = UDim2.fromScale(backX - margin, y)
			ribbon.ImageTransparency = 0.6
			FighterScene.tween(
				ribbon,
				SWEEP_TIME,
				{ Position = UDim2.fromScale(frontX + margin, y) },
				Enum.EasingStyle.Sine
			)
			FighterScene.tween(ribbon, SWEEP_TIME * 0.3, { ImageTransparency = 0.1 })
			FighterScene.tweenLater(SWEEP_TIME * 0.6, ribbon, SWEEP_TIME * 0.4, { ImageTransparency = 1 })
			SceneClock.delay(SWEEP_TIME, ribbon.Destroy, ribbon)
		end)
	end
	sweep(holder, VEIL, feetY - SHOULDERS * height, CATCH_TIME)
	sweep(ground, REFLECTION, feetY, CATCH_TIME + REFLECTION_LAG)

	-- The veil breaks into curls that move aside as the copies slide out; the copies wink.
	FighterScene.after(holder, COPIES_TIME, function()
		scene.heal()
	end)
	for _, spot in team do
		local shoulder = fromFeet(spot, Vector2.new(0.1, SHOULDERS))
		if veil then
			FighterScene.after(holder, COPIES_TIME, function()
				local curl = FighterScene.image("Curl", veil, 3, holder)
				curl.Size = heights(CURL)
				curl.Position = shoulder
				curl.ImageTransparency = 0.2
				FighterScene.tween(curl, 0.3, {
					Position = shoulder + UDim2.fromScale(0.35 * height / ASPECT, -0.1 * height),
					ImageTransparency = 1,
					Rotation = -20,
				})
				SceneClock.delay(0.3, curl.Destroy, curl)
			end)
		end
		FighterScene.pop(holder, "CopyWink", pieces.wink, fromFeet(spot, COPY_SHOULDER), ACTIVE_TIME, {
			from = 0.3,
			to = 1.1,
			time = 0.3,
			zIndex = 5,
		})
	end
	FighterScene.after(holder, ACTIVE_TIME, function()
		scene.impact(FighterScene.middle(team))
	end)
end

return Mirage
