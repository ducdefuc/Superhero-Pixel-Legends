--!strict
-- Nicholas Furios's Field Orders (designed by Codex, batch 5): he raises his radio and signal arcs
-- light up at its antenna as his ID card slides up over him and turns face-on. The radio checks in
-- with the team from back to front: a cyan signal fan opens over each living hero's back shoulder
-- and an echo skims out along the floor at their feet. Then he gives the order (the impact): every
-- hero's shoulder receiver lights up at once (BattleView keeps the receivers on while the orders
-- last, sweeping bright with each of their attacks, which come 1.5x as fast), and a small blue card
-- rises over each teammate as they get their energy. His card tilts away back down to the radio.
-- No damage. Pieces: signal, card, receiver1, receiver2, receiver3.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot

local ASPECT = BattleLayout.ASPECT

local RAISE_TIME = 0.35
-- The radio checks: the first, the time between them, and the last they may come.
local FIRST_CHECK = 0.58
local CHECK_GAP = 0.11
local LAST_CHECK = 0.94
local ORDER_TIME = 1.08
local DONE_TIME = 1.74
local POSE_TIME = 1.6
-- His radio's antenna in his ultimate pose (his widths across, heights up), and where his card
-- rises to (his heights up).
local ANTENNA = Vector2.new(0.33, 0.9)
local CARD_UP = 1.42
-- Sizes against the signal piece (its size is the team check's): at the radio.
local RADIO_SIGNAL = 0.56 / 0.82
-- On each hero (its heights): the fan over its back shoulder, the floor echo's size, and where
-- the energy card rises from and how far.
local FAN_AT = Vector2.new(-0.32, 1)
local ECHO = Vector2.new(0.96, 0.18)
local ENERGY_CARD = 0.42 / 1.45
local ENERGY_RISE = 0.28

local FieldOrders = {}
FieldOrders.noHits = true

-- A point on `spot`, `at` its own heights back-or-forward and up.
local function onSpot(spot: Spot, at: Vector2): UDim2
	return FighterScene.fromFeet(spot.feet, spot.height, at)
end

function FieldOrders.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "FieldOrders", DONE_TIME + 0.4)
	local ground = FighterScene.holder(scene.groundLayer, "FieldOrdersEcho", DONE_TIME + 0.4)
	local home = scene.home()
	local height = scene.hero.height
	scene.holdPose(POSE_TIME)
	local antenna = scene.onHero(ANTENNA)
	local cardAt = FighterScene.fromFeet(home, height, Vector2.new(0.15, CARD_UP))

	-- The radio's arcs light from small to large; at the end the outer arc closes into it.
	local signal = pieces.signal
	FighterScene.pop(holder, "RadioSignal", signal, antenna, 0, {
		from = RADIO_SIGNAL * 0.3,
		to = RADIO_SIGNAL,
		time = RAISE_TIME + 0.3,
		anchor = Vector2.new(0, 0.5),
	})
	FighterScene.pop(holder, "RadioClose", signal, antenna, ORDER_TIME + 0.2, {
		from = RADIO_SIGNAL,
		to = RADIO_SIGNAL * 0.2,
		time = DONE_TIME - ORDER_TIME - 0.2,
		anchor = Vector2.new(0, 0.5),
	})

	-- His card: slides up edge-on, turns face-on, holds through the order, then tilts away back down.
	local card = pieces.card
	if card then
		local label = FighterScene.image("Card", card, 4, holder)
		label.Position = antenna
		label.Size = UDim2.fromScale(0, card.size.Y.Scale * 0.5)
		FighterScene.tween(label, RAISE_TIME, { Position = cardAt, Size = card.size }, Enum.EasingStyle.Back)
		FighterScene.tweenLater(ORDER_TIME, label, DONE_TIME - ORDER_TIME, {
			Position = antenna,
			Size = UDim2.fromScale(0, card.size.Y.Scale * 0.4),
			ImageTransparency = 0.6,
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		SceneClock.delay(DONE_TIME, label.Destroy, label)
	end

	-- The radio checks, back to front.
	local team = FighterScene.living(scene)
	table.sort(team, function(a: Spot, b: Spot)
		return a.feet.X.Scale < b.feet.X.Scale
	end)
	local gap = if #team > 1 then math.min(CHECK_GAP, (LAST_CHECK - FIRST_CHECK) / (#team - 1)) else CHECK_GAP
	for number, spot in team do
		local at = FIRST_CHECK + (number - 1) * gap
		FighterScene.pop(holder, "Check", signal, onSpot(spot, FAN_AT), at, {
			from = 0.3,
			to = 1,
			time = 0.35,
			anchor = Vector2.new(0, 0.5),
			zIndex = 4,
		})
		if signal then
			FighterScene.after(ground, at, function()
				local echo = FighterScene.image("Echo", signal, 1, ground)
				echo.AnchorPoint = Vector2.new(0.5, 0.5)
				echo.Position = spot.feet
				echo.Size = UDim2.fromScale(ECHO.X * spot.height / ASPECT, ECHO.Y * spot.height)
				echo.ImageTransparency = 0.3
				FighterScene.tween(echo, 0.35, {
					Position = spot.feet - UDim2.fromScale(0.4 * spot.height / ASPECT, 0),
					ImageTransparency = 1,
				})
				SceneClock.delay(0.35, echo.Destroy, echo)
			end)
		end
	end

	-- The order: the haste goes up on everyone, and the others' energy cards rise.
	FighterScene.after(holder, ORDER_TIME, function()
		scene.heal()
		scene.impact(FighterScene.middle(team))
	end)
	if card then
		for _, spot in scene.allies do
			FighterScene.after(holder, ORDER_TIME, function()
				local label = FighterScene.image("EnergyCard", card, 4, holder)
				local head = onSpot(spot, Vector2.new(0, 1.05))
				label.Position = head
				label.Size = UDim2.fromScale(card.size.X.Scale * ENERGY_CARD, card.size.Y.Scale * ENERGY_CARD)
				FighterScene.grow(label, 0.3, 1, 0.12, Enum.EasingStyle.Back)
				FighterScene.tween(label, 0.5, { Position = head - UDim2.fromScale(0, ENERGY_RISE * spot.height) })
				FighterScene.fade(label, 0.25, 0.3)
				SceneClock.delay(0.55, label.Destroy, label)
			end)
		end
	end
end

return FieldOrders
