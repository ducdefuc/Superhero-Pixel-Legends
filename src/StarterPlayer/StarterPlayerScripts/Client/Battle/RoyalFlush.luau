--!strict
-- Gamble's Royal Flush (designed by Claude, R2, 2026-12-13): he springs into his ultimate pose and
-- deals a fan of cards above his hand, one card for each hit, each glowing pink with the charge
-- he puts into it. Then he flicks them out one after another, each card streaking to the enemy the
-- server drew for it. Each card blows up in a pink burst on the enemy (its hit), and the suit it
-- drew pops up on the blast and floats away: a red heart (the hero with the least HP heals), a
-- blue diamond (Armor break), a green club (Burn) or a black spade (double damage, a bigger blast).
-- The last card lands hardest.
-- Pieces: charged, card, burst, star, ring, flare, and the suits hearts, diamonds, clubs, spades
-- (his gamble_suits.png).

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot

local ASPECT = BattleLayout.ASPECT

-- His throwing hand on his ultimate pose (his widths across, heights up from his feet).
local HAND = Vector2.new(0.5, 0.66)
-- The fan: its cards stand FAN_RADIUS hero heights out from his hand, spread over FAN_SPREAD
-- degrees, the first dealt at DEAL_START and the rest DEAL_GAP apart.
local FAN_RADIUS = 0.36
local FAN_SPREAD = 110
local DEAL_START = 0.08
local DEAL_GAP = 0.07
-- The charge glows on the fan for CHARGE_TIME after the last card is dealt.
local CHARGE_TIME = 0.22
-- The throws: THROW_GAP apart, each FLIGHT long.
local THROW_GAP = 0.12
local FLIGHT = 0.2
-- The suit on the blast (under the damage numbers, which show over the enemy's head): it pops
-- SUIT_UP hero heights above the enemy's middle as the blast opens, floats SUIT_RISE higher and
-- fades over SUIT_TIME.
local SUIT_UP = 0.08
local SUIT_RISE = 0.22
local SUIT_TIME = 0.8
-- How much bigger a spades card's blast is (it deals double).
local SPADES_BLAST = 1.45

local SUIT_PIECES = {
	Hearts = "hearts",
	Diamonds = "diamonds",
	Clubs = "clubs",
	Spades = "spades",
}

local RoyalFlush = {}

function RoyalFlush.play(scene: Scene)
	local pieces = scene.pieces
	local height = scene.hero.height
	local hits = scene.hits
	local count = #hits
	local hand = scene.onHero(HAND)
	local throwStart = DEAL_START + math.max(0, count - 1) * DEAL_GAP + CHARGE_TIME
	local lastLand = throwStart + math.max(0, count - 1) * THROW_GAP + FLIGHT
	local doneTime = lastLand + SUIT_TIME
	local holder = FighterScene.holder(scene.effectLayer, "RoyalFlush", doneTime + 0.3)
	scene.holdPose(lastLand + 0.15)

	-- A pink flare at his hand as he springs.
	FighterScene.pop(holder, "Flare", pieces.flare, hand, 0, { from = 0.3, to = 1, time = 0.35, zIndex = 5 })

	-- The fan: one charged card for each hit, dealt left to right above his hand.
	local fanCards: { ImageLabel? } = {}
	local fanSpots: { UDim2 } = {}
	for index = 1, count do
		local share = if count > 1 then (index - 1) / (count - 1) else 0.5
		local angle = math.rad(-FAN_SPREAD / 2 + share * FAN_SPREAD)
		local spot = hand
			+ UDim2.fromScale(math.sin(angle) * FAN_RADIUS * height / ASPECT, -math.cos(angle) * FAN_RADIUS * height)
		fanSpots[index] = spot
		local dealAt = DEAL_START + (index - 1) * DEAL_GAP
		local charged = pieces.charged
		if charged then
			FighterScene.after(holder, dealAt, function()
				local card = FighterScene.image("FanCard", charged, 5, holder)
				card.Position = hand
				card.Rotation = math.deg(angle)
				FighterScene.tween(card, 0.1, { Position = spot }, Enum.EasingStyle.Quad)
				-- The charge: it swells and settles as the fan fills.
				local scale = FighterScene.grow(card, 0.5, 1.15, 0.12, Enum.EasingStyle.Back)
				FighterScene.tweenLater(0.12, scale, 0.18, { Scale = 1 }, Enum.EasingStyle.Sine)
				fanCards[index] = card
			end)
		end
		FighterScene.pop(
			holder,
			"Star",
			pieces.star,
			spot,
			dealAt + 0.08,
			{ from = 0.3, to = 0.8, time = 0.22, zIndex = 6 }
		)
	end

	-- The throws, in the order the battle dealt the hits.
	for index, hit in hits do
		local spot: Spot = hit.spot
		local target = spot.center
		local throwAt = throwStart + (index - 1) * THROW_GAP
		local landAt = throwAt + FLIGHT
		local isLast = index == count
		local spades = hit.suit == "Spades"
		FighterScene.after(holder, throwAt, function()
			local card = fanCards[index]
			if card then
				card:Destroy()
				fanCards[index] = nil
			end
		end)
		FighterScene.throw(holder, "Card", pieces.card, fanSpots[index], target, FLIGHT, throwAt, function() end)
		FighterScene.after(holder, landAt, function()
			hit.land()
			if hit.suit == "Hearts" then
				scene.heal()
			end
			if isLast then
				scene.impact(target)
			end
		end)

		-- The blast on the enemy: bigger for spades and the last card.
		local blast = (if spades then SPADES_BLAST else 1) * (if isLast then 1.2 else 1)
		FighterScene.pop(
			holder,
			"Burst",
			pieces.burst,
			target,
			landAt,
			{ from = 0.4, to = blast, time = 0.32, zIndex = 6 }
		)
		FighterScene.pop(
			holder,
			"Ring",
			pieces.ring,
			target,
			landAt,
			{ from = 0.3, to = blast * 1.1, time = 0.28, zIndex = 5 }
		)
		if spades then
			FighterScene.pop(
				holder,
				"SpadeStar",
				pieces.star,
				target,
				landAt + 0.04,
				{ from = 0.5, to = 1.4, time = 0.3, zIndex = 7 }
			)
		end

		-- The suit it drew, popping up over the blast and floating away.
		local suitName = if hit.suit then SUIT_PIECES[hit.suit] else nil
		local suit = if suitName then pieces[suitName] else nil
		if suit then
			FighterScene.after(holder, landAt, function()
				local above = target - UDim2.fromScale(0, SUIT_UP * height)
				local label = FighterScene.image("Suit", suit, 8, holder)
				label.Position = above
				FighterScene.grow(label, 0.3, if spades then 1.2 else 1, 0.18, Enum.EasingStyle.Back)
				FighterScene.tween(
					label,
					SUIT_TIME,
					{ Position = above - UDim2.fromScale(0, SUIT_RISE * height) },
					Enum.EasingStyle.Sine
				)
				FighterScene.fade(label, SUIT_TIME * 0.4, SUIT_TIME * 0.6)
				SceneClock.delay(SUIT_TIME, label.Destroy, label)
			end)
		end
	end

	FighterScene.after(holder, lastLand + 0.05, function()
		FighterScene.landAll(scene)
	end)
end

return RoyalFlush
