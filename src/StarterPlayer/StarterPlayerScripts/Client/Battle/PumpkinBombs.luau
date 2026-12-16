--!strict
-- Green Imp's Pumpkin Bombs (designed by Codex, batch 7): crouched on his glider at home, he lifts
-- off a little and rocks back as a green jet wash flickers under it and the pumpkin in his hand
-- glows. He pitches two quick handfuls of three, the glider's nose dipping with each throw. Every
-- pumpkin tumbles over the team, rights itself and plants stem-up at its enemy's toes with a little
-- skid of orange; it blinks twice like a jack-o'-lantern, then blows up through a yellow flash
-- into an orange blast, smoke rolling away behind the enemy (that hit). The last blast is the big
-- jagged one (the impact), with two puffs of smoke rolling apart. Then the jet pinches out and the
-- glider settles. Each pumpkin goes to its own hit's enemy (picked at random); a second or third on
-- the same enemy plants beside the first so their fuses stay readable.
-- Pieces: jet, bomb, litBomb, skid, flash, blast, fireball, bigBlast, smoke.

local TweenService = game:GetService("TweenService")

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

-- His bomb hand and the glider's jet in his ultimate pose (his widths across, heights up).
local HAND = Vector2.new(0.45, 0.62)
local JET = Vector2.new(0.05, 0.15)
-- The glider lifts this far (hero heights) and rocks back this many degrees as it does.
local LIFT = 0.12
local ROCK = 6
local NOD = 5
-- When each pumpkin is thrown, how long it flies, and after planting when it blinks and blows.
local THROWS = { 0.36, 0.47, 0.58, 0.94, 1.05, 1.16 }
local FLIGHT_TIME = 0.31
local BLINKS = { 0.06, 0.13 }
local BLINK_TIME = 0.035
local FUSE = 0.19
-- The rock back between the two handfuls.
local RESET_TIME = 0.84
-- A pumpkin clears the team's highest head by this (hero heights); repeats on one enemy plant at
-- these places (its heights toward its back).
local CLEAR = 0.28
local PLACES = { 0, -0.16, 0.16 }
-- The blast opens this far up (hero heights over the enemy's feet).
local BLAST_UP = 0.56
-- Sizes against the pieces' own.
local FLASH = 0.5 / 0.78
local SMOKE = 0.76 / 0.9

local PumpkinBombs = {}

-- A point on `spot`, `at` its heights across (forward is plus) and up.
local function onSpot(spot: Spot, at: Vector2): UDim2
	return FighterScene.fromFeet(spot.feet, spot.height, at)
end

-- A puff of smoke behind `spot` that swells, rolls `drift` hero heights back and fades.
local function puff(ground: Frame, piece: Piece?, spot: Spot, delay: number, scale: number, drift: number)
	if piece == nil then
		return
	end
	FighterScene.after(ground, delay, function()
		local label = FighterScene.image("Smoke", piece, 1, ground)
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Position = onSpot(spot, Vector2.new(0.25, 0))
		label.Size = UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * scale)
		label.ImageTransparency = 0.2
		FighterScene.grow(label, 0.5, 1.15, 0.3)
		FighterScene.tween(label, 0.7, {
			Position = onSpot(spot, Vector2.new(0.25 + drift, 0.1)),
			ImageTransparency = 1,
		}, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
		SceneClock.delay(0.7, label.Destroy, label)
	end)
end

function PumpkinBombs.play(scene: Scene)
	local pieces = scene.pieces
	local hits = scene.hits
	local count = math.min(#hits, #THROWS)
	local lastBlow = if count > 0 then THROWS[count] + FLIGHT_TIME + FUSE else 0.6
	local settleAt = math.max(lastBlow + 0.08, 0.9)
	local doneTime = settleAt + 0.46
	local holder = FighterScene.holder(scene.effectLayer, "PumpkinBombs", doneTime + 0.8)
	local ground = FighterScene.holder(scene.groundLayer, "PumpkinBombsSmoke", doneTime + 0.8)
	local height = scene.hero.height
	local home = scene.home()
	local up = UDim2.fromScale(0, -LIFT * height)
	local hand = scene.onHero(HAND) + up
	local jetAt = scene.onHero(JET)

	-- The glider: a copy of him that lifts off, rocks back and settles at the end.
	scene.setHidden(true)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	local frame = flyer.frame
	FighterScene.tween(frame, 0.36, { Position = home + up }, Enum.EasingStyle.Sine)
	FighterScene.tween(frame, 0.18, { Rotation = -ROCK })
	FighterScene.tweenLater(0.18, frame, 0.18, { Rotation = 0 }, Enum.EasingStyle.Sine)
	for _, at in THROWS do
		if at <= THROWS[count] then
			FighterScene.after(holder, at, function()
				FighterScene.tween(frame, 0.03, { Rotation = NOD })
				FighterScene.tweenLater(0.03, frame, 0.08, { Rotation = 0 }, Enum.EasingStyle.Sine)
			end)
		end
	end
	if count > 3 then
		FighterScene.after(holder, RESET_TIME, function()
			FighterScene.tween(frame, 0.04, { Rotation = -ROCK })
			FighterScene.tweenLater(0.04, frame, 0.06, { Rotation = 0 }, Enum.EasingStyle.Sine)
		end)
	end
	FighterScene.after(holder, settleAt, function()
		FighterScene.tween(frame, 0.4, { Position = home, Rotation = 0 }, Enum.EasingStyle.Sine)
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

	-- The jet wash under the glider, flickering, down and back from the jet.
	local jet = pieces.jet
	if jet then
		FighterScene.after(ground, 0, function()
			local label = FighterScene.image("Jet", jet, 2, ground)
			label.AnchorPoint = Vector2.new(1, 0.5)
			label.Position = jetAt
			label.Rotation = -15
			label.ImageTransparency = 0.1
			FighterScene.grow(label, 0.3, 1, 0.2)
			FighterScene.tween(label, 0.36, { Position = jetAt + up }, Enum.EasingStyle.Sine)
			local flicker = TweenService:Create(
				label,
				SceneClock.tweenInfo(0.07, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true),
				{ ImageTransparency = 0.5 }
			)
			flicker:Play()
			SceneClock.delay(settleAt, function()
				flicker:Cancel()
				if label.Parent then
					FighterScene.tween(label, 0.3, {
						Position = jetAt,
						Size = UDim2.fromScale(0, jet.size.Y.Scale * 0.5),
						ImageTransparency = 1,
					})
				end
			end)
			SceneClock.delay(settleAt + 0.3, label.Destroy, label)
		end)
	end

	-- The pumpkin in his hand glows.
	local bomb, litBomb = pieces.bomb, pieces.litBomb
	if litBomb then
		FighterScene.after(holder, 0, function()
			local label = FighterScene.image("Glow", litBomb, 5, holder)
			label.Position = scene.onHero(HAND)
			label.ImageTransparency = 1
			FighterScene.tween(label, 0.36, { Position = hand }, Enum.EasingStyle.Sine)
			FighterScene.tween(label, 0.3, { ImageTransparency = 0 }, Enum.EasingStyle.Linear)
			SceneClock.delay(0.36, label.Destroy, label)
		end)
	end

	-- The team's highest head, for the throws to clear.
	local top = home.Y.Scale - height
	for _, spot in scene.team do
		top = math.min(top, spot.feet.Y.Scale - spot.height)
	end
	local apexY = top - CLEAR * height

	local picks: { [Spot]: number } = {}
	for k = 1, count do
		local hit = hits[k]
		local spot = hit.spot
		local last = k == count
		local throw = THROWS[k]
		local plant = throw + FLIGHT_TIME
		local blow = plant + FUSE
		local pick = (picks[spot] or 0) + 1
		picks[spot] = pick
		local feet = onSpot(spot, Vector2.new(PLACES[(pick - 1) % #PLACES + 1], 0))
		local bombSize = if bomb then bomb.size.Y.Scale else 0.36 * height
		local landing = UDim2.fromScale(feet.X.Scale, feet.Y.Scale - bombSize / 2)

		-- The throw: it tumbles once over the team and rights itself as it comes down.
		if bomb then
			FighterScene.after(holder, throw, function()
				local box = Instance.new("Frame")
				box.Name = "Pumpkin"
				box.BackgroundTransparency = 1
				box.AnchorPoint = Vector2.new(0.5, 0.5)
				box.Size = bomb.size
				box.Position = hand
				box.ZIndex = 4
				box.Parent = holder
				local art = FighterScene.image("Art", bomb, 4, box)
				art.Position = UDim2.fromScale(0.5, 0.5)
				art.Size = UDim2.fromScale(1, 1)
				local middleY = (hand.Y.Scale + landing.Y.Scale) / 2
				local lift = math.max(0.3 * height, middleY - apexY)
				local half = FLIGHT_TIME / 2
				FighterScene.tween(box, FLIGHT_TIME, { Position = landing }, Enum.EasingStyle.Linear)
				FighterScene.tween(art, half, { Position = UDim2.fromScale(0.5, 0.5 - lift / bomb.size.Y.Scale) })
				FighterScene.tweenLater(half, art, half, {
					Position = UDim2.fromScale(0.5, 0.5),
				}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				FighterScene.tween(art, FLIGHT_TIME, { Rotation = 360 }, Enum.EasingStyle.Quad)
				SceneClock.delay(FLIGHT_TIME, box.Destroy, box)
			end)
		end

		-- Planted: a skid at its toes, two blinks, then it blows.
		local skid = pieces.skid
		if skid then
			FighterScene.after(ground, plant, function()
				local label = FighterScene.image("Skid", skid, 2, ground)
				label.Position = feet
				FighterScene.grow(label, 0.5, 1, 0.08)
				FighterScene.fade(label, 0.1, 0.05)
				SceneClock.delay(0.15, label.Destroy, label)
			end)
		end
		if bomb then
			FighterScene.after(holder, plant, function()
				local label = FighterScene.image("Planted", bomb, 4, holder)
				label.Position = landing
				local lit = if litBomb then FighterScene.image("Blink", litBomb, 5, holder) else nil
				if lit then
					lit.Position = landing
					lit.Visible = false
				end
				for _, at in BLINKS do
					SceneClock.delay(at, function()
						if lit and lit.Parent then
							lit.Visible = true
							SceneClock.delay(BLINK_TIME, function()
								lit.Visible = false
							end)
						end
					end)
				end
				SceneClock.delay(FUSE, function()
					label:Destroy()
					if lit then
						lit:Destroy()
					end
				end)
			end)
		end

		-- The blast.
		FighterScene.after(holder, blow, function()
			hit.land()
			if last then
				scene.impact(onSpot(spot, Vector2.new(0, BLAST_UP)))
			end
		end)
		local flash = if last then 1 else FLASH
		FighterScene.pop(holder, "Flash", pieces.flash, landing, blow, {
			from = flash * 0.3,
			to = flash,
			time = 0.2,
			zIndex = 5,
		})
		local blast = if last then pieces.bigBlast elseif k == 4 then pieces.fireball else pieces.blast
		FighterScene.pop(holder, "Blast", blast, onSpot(spot, Vector2.new(0, BLAST_UP)), blow + 0.03, {
			from = 0.3,
			time = if last then 0.6 else 0.45,
			zIndex = 4,
		})
		if last then
			puff(ground, pieces.smoke, spot, blow + 0.05, 1, 0.6)
			puff(ground, pieces.smoke, spot, blow + 0.08, 1, -0.5)
		else
			puff(ground, pieces.smoke, spot, blow + 0.05, SMOKE, 0.45)
		end
	end
	FighterScene.after(holder, lastBlow, function()
		FighterScene.landAll(scene)
	end)
end

return PumpkinBombs
