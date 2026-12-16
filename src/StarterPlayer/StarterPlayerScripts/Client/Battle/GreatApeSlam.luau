--!strict
-- Mpaku's Great Ape Slam (T1, 2026-12-12): he winds up, a golden arc swinging off his club, and
-- leaps high onto the front enemy. He comes down club first: the club slams into the ground in a
-- burst of fire and dust, a crack splits the ground under the enemies at the front and a golden
-- shock ring spreads out over it. Each enemy is hit as the crack reaches it (and it's Weakened);
-- the first hit is the impact. Rocks fly off and dust rolls away, then he leaps home. He Taunts
-- after it (its status icon shows). Pieces: swing, slam, blast, crack, ring, rock, rock2, dust.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot

local CHARGE_TIME = 0.35
local LEAP_TIME = 0.42
-- How high the leap goes, in his heights.
local LEAP_LIFT = 1.1
-- He lands this share of the way from touching the front enemy to standing on it.
local OVERLAP = 0.25
-- The crack runs from his club to the back of the enemies it hits in this long.
local CRACK_TIME = 0.22
-- His club in his wind-up (ultimate pose), in his heights from his feet.
local CLUB = Vector2.new(0.35, 0.3)
local HOME_TIME = 0.4
local HOME_LIFT = 0.5
-- The rocks: how far they fly (canvas widths), how high (canvas heights) and how long.
local ROCK_THROWS = { { -0.07, 0.12, 0.55 }, { 0.06, 0.16, 0.6 }, { 0.12, 0.1, 0.5 }, { -0.03, 0.18, 0.65 } }

local GreatApeSlam = {}

function GreatApeSlam.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "GreatApeSlam", 3)
	local ground = FighterScene.holder(scene.groundLayer, "GreatApeSlamGround", 3)
	local home = scene.home()
	local height = scene.hero.height
	if #scene.targets == 0 then
		return
	end

	-- Front to back.
	local order: { number } = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a: number, b: number)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local front: Spot = scene.targets[order[1]]
	local back: Spot = scene.targets[order[#order]]
	local feet = FighterScene.strikeFeet(scene, front, OVERLAP)
	local land = CHARGE_TIME + LEAP_TIME
	-- Where the club meets the ground: just in front of him.
	local strike = UDim2.fromScale(feet.X.Scale + scene.hero.width * 0.35, feet.Y.Scale)

	-- The wind-up: a golden arc swings off his club.
	scene.holdPose(CHARGE_TIME + 0.05)
	FighterScene.pop(holder, "Swing", pieces.swing, FighterScene.fromFeet(home, height, CLUB), 0.05, {
		from = 0.5,
		to = 1.1,
		time = 0.35,
		rotation = -20,
		zIndex = 5,
	})

	-- The leap, club first.
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	flyer.frame.Visible = false
	FighterScene.after(holder, CHARGE_TIME, function()
		scene.setHidden(true)
		flyer.frame.Visible = true
		FighterScene.hop(flyer, feet, LEAP_TIME, height * LEAP_LIFT)
	end)

	-- The slam.
	FighterScene.pop(holder, "Slam", pieces.slam, strike, land, {
		anchor = Vector2.new(0.5, 1),
		from = 0.5,
		to = 1.1,
		time = 0.6,
		zIndex = 5,
	})
	FighterScene.pop(holder, "Blast", pieces.blast, strike, land + 0.03, {
		anchor = Vector2.new(0.5, 1),
		from = 0.4,
		to = 1.15,
		time = 0.7,
		zIndex = 3,
	})
	-- The crack splits the ground from his club to the back of the enemies it hits.
	local crack = pieces.crack
	if crack then
		local reach = math.max(back.feet.X.Scale + back.width * 0.4, strike.X.Scale + crack.size.X.Scale * 0.5)
		FighterScene.after(ground, land, function()
			local box = Instance.new("Frame")
			box.Name = "Crack"
			box.BackgroundTransparency = 1
			box.ClipsDescendants = true
			box.AnchorPoint = Vector2.new(0, 0.5)
			box.Position = strike
			box.Size = UDim2.fromScale(0, crack.size.Y.Scale)
			box.Parent = ground
			local width = reach - strike.X.Scale
			local art = FighterScene.image("Art", crack, 1, box)
			art.AnchorPoint = Vector2.new(0, 0.5)
			art.Position = UDim2.fromScale(0, 0.5)
			local function fit()
				local now = box.Size.X.Scale
				art.Size = UDim2.fromScale(if now > 0 then width / now else 0, 1)
			end
			fit()
			box:GetPropertyChangedSignal("Size"):Connect(fit)
			FighterScene.tween(box, CRACK_TIME, { Size = UDim2.fromScale(width, crack.size.Y.Scale) })
			FighterScene.tweenLater(CRACK_TIME + 0.5, art, 0.4, { ImageTransparency = 1 })
		end)
	end
	-- The shock ring spreads out over the front enemies.
	local ringAt = UDim2.fromScale((strike.X.Scale + back.feet.X.Scale) / 2, strike.Y.Scale)
	FighterScene.pop(ground, "Ring", pieces.ring, ringAt, land + 0.05, { from = 0.3, to = 1.1, time = 0.55 })

	-- Each enemy is hit as the crack reaches it.
	local span = math.max(back.feet.X.Scale - strike.X.Scale, 0.001)
	for number, index in order do
		local spot: Spot = scene.targets[index]
		local share = math.clamp((spot.feet.X.Scale - strike.X.Scale) / span, 0, 1)
		local at = land + CRACK_TIME * share
		FighterScene.after(holder, at, function()
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
			if number == 1 then
				scene.impact(spot.center)
			end
		end)
	end

	-- Rocks fly, dust rolls away.
	for number, throw in ROCK_THROWS do
		local piece = if number % 2 == 1 then pieces.rock else pieces.rock2
		local from = strike - UDim2.fromScale(0, height * 0.2)
		local to = UDim2.fromScale(strike.X.Scale + throw[1], strike.Y.Scale)
		FighterScene.arc(holder, "Rock", piece, from, to, throw[2], throw[3], land + 0.02, 220 * (number % 2 * 2 - 1))
	end
	FighterScene.pop(ground, "Dust", pieces.dust, strike, land + 0.08, {
		anchor = Vector2.new(0.5, 1),
		from = 0.6,
		to = 1.2,
		time = 0.8,
	})

	-- He leaps home.
	local leave = land + 0.55
	FighterScene.after(holder, leave, function()
		FighterScene.hop(flyer, home, HOME_TIME, height * HOME_LIFT)
	end)
	FighterScene.after(holder, leave + HOME_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	SceneClock.delay(leave + HOME_TIME + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)
end

return GreatApeSlam
