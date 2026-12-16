--!strict
-- Stretchy Hero's Elastic Wall (designed by Codex, batch 6): arms stretched out, his upper palm
-- lights, then his lower one, and a short strap of blue light draws out of each glove. The straps
-- reach on past the team and pull open a broad blue crescent standing in front of the front hero,
-- convex side to the enemies, with a pale ring flattening under it. The wall bows forward with the
-- straps following its tips and springs back straight: a brace springs up in front of every living
-- hero and a shield badge flashes in the wall (the shield goes up, the impact). BattleView keeps
-- each hero's brace up while the shield lasts; it presses back and flashes when that hero is hit.
-- The wall folds flat, its two tips zip back along the straps into his gloves and the ring fades.
-- No damage. Pieces: glint, upperStrap, lowerStrap, rim, ring, badge.

local RunService = game:GetService("RunService")

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene

local ASPECT = BattleLayout.ASPECT

-- The front glove on his widened body, in hero heights.
local UPPER_HAND = Vector2.new(0.44, 0.55)
local LOWER_HAND = Vector2.new(0.44, 0.4)
-- The straps first draw this far out of the gloves (his heights).
local STRAP_START = 0.25
local OPEN_TIME = 0.36
local BOW_TIME = 0.72
local SHIELD_TIME = 0.96
local FOLD_TIME = 1.16
local HOME_TIME = 1.62
local DONE_TIME = 1.86
-- The wall: its middle this high, at least this far in front of the front hero's feet and of his
-- far glove (his heights); this tall and wide, bowing this far forward. Its tips sit this share of
-- its width back from its middle and this share of its height up and down.
local WALL_UP = 0.83
local WALL_AHEAD = 0.55
local WALL_PAST_GLOVE = 0.6
local WALL_SIZE = Vector2.new(0.72, 1.66)
local WALL_BOW = 0.16
local TIP_BACK = 0.25
local TIP_REACH = 0.46
-- The ring under the wall (his heights across and up).
local RING = Vector2.new(1.32, 0.19)

local ElasticWall = {}
ElasticWall.noHits = true

function ElasticWall.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "ElasticWall", DONE_TIME + 0.2)
	local ground = FighterScene.holder(scene.groundLayer, "ElasticWallRing", DONE_TIME + 0.2)
	local height = scene.hero.height
	scene.holdPose(HOME_TIME)
	local hands = {
		FighterScene.fromFeet(scene.hero.feet, height, UPPER_HAND),
		FighterScene.fromFeet(scene.hero.feet, height, LOWER_HAND),
	}
	local straps = { pieces.upperStrap, pieces.lowerStrap }

	-- Where the wall stands: in front of the front hero, and well past his gloves.
	local team = FighterScene.living(scene)
	local front = team[1]
	for _, spot in team do
		if spot.feet.X.Scale > front.feet.X.Scale then
			front = spot
		end
	end
	local function heightsAcross(heights: number): number
		return heights * height / ASPECT
	end
	local wallX =
		math.max(front.feet.X.Scale + heightsAcross(WALL_AHEAD), hands[1].X.Scale + heightsAcross(WALL_PAST_GLOVE))
	local wallHome = UDim2.fromScale(wallX, front.feet.Y.Scale - WALL_UP * height)
	local wallSize = UDim2.fromScale(heightsAcross(WALL_SIZE.X), WALL_SIZE.Y * height)

	-- The palms light, the upper one first.
	for number, hand in hands do
		FighterScene.pop(
			holder,
			"Palm",
			pieces.glint,
			hand,
			(number - 1) * 0.12,
			{ from = 0.3, time = 0.3, zIndex = 4 }
		)
		FighterScene.pop(holder, "Palm", pieces.glint, hand, SHIELD_TIME, { from = 0.4, time = 0.3, zIndex = 4 })
	end

	-- The wall: opens from a sliver, bows forward and springs back, then folds flat.
	local rim = pieces.rim
	local wall: ImageLabel? = nil
	if rim then
		FighterScene.after(holder, OPEN_TIME, function()
			local label = FighterScene.image("Wall", rim, 3, holder)
			label.Position = wallHome
			label.Size = UDim2.fromScale(wallSize.X.Scale * 0.15, wallSize.Y.Scale * 0.2)
			label.ImageTransparency = 0.1
			wall = label
			FighterScene.tween(label, BOW_TIME - OPEN_TIME, { Size = wallSize }, Enum.EasingStyle.Back)
			local bow = wallHome + UDim2.fromScale(heightsAcross(WALL_BOW), 0)
			FighterScene.tweenLater(BOW_TIME - OPEN_TIME, label, 0.14, { Position = bow }, Enum.EasingStyle.Sine)
			FighterScene.tweenLater(
				BOW_TIME - OPEN_TIME + 0.14,
				label,
				SHIELD_TIME - BOW_TIME - 0.14,
				{ Position = wallHome },
				Enum.EasingStyle.Back
			)
			FighterScene.tweenLater(FOLD_TIME - OPEN_TIME, label, 0.2, {
				Size = UDim2.fromScale(wallSize.X.Scale, 0.1 * height),
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			FighterScene.tweenLater(FOLD_TIME - OPEN_TIME + 0.2, label, 0.12, { ImageTransparency = 1 })
		end)
	end
	FighterScene.pop(holder, "Badge", pieces.badge, wallHome, SHIELD_TIME, { from = 0.3, time = 0.5, zIndex = 4 })

	-- The ring flattens out under the wall, then fades.
	local ring = pieces.ring
	if ring then
		FighterScene.after(ground, OPEN_TIME, function()
			local label = FighterScene.image("Ring", ring, 1, ground)
			label.Position = UDim2.fromScale(wallX, front.feet.Y.Scale)
			label.Size = UDim2.fromScale(heightsAcross(RING.X) * 0.3, RING.Y * height * 3)
			label.ImageTransparency = 0.3
			FighterScene.tween(label, BOW_TIME - OPEN_TIME, {
				Size = UDim2.fromScale(heightsAcross(RING.X), RING.Y * height),
			}, Enum.EasingStyle.Back)
			FighterScene.tweenLater(FOLD_TIME - OPEN_TIME, label, HOME_TIME - FOLD_TIME, { ImageTransparency = 1 })
		end)
	end

	-- The straps: each runs from its glove to its tip of the wall (or, before the wall opens, a short
	-- way out), and at the end the tips zip back into the gloves.
	local labels: { ImageLabel } = {}
	for number, strap in straps do
		if strap then
			-- Pass under the formation so the upper band never masks an ally's HP.
			local label = FighterScene.image("Strap", strap, 2, ground)
			label.ImageTransparency = 1
			labels[number] = label
		end
	end
	local started = SceneClock.clock()
	local connection: RBXScriptConnection? = nil
	connection = SceneClock.connect(RunService.Heartbeat, function()
		local now = SceneClock.clock() - started
		if holder.Parent == nil or now > HOME_TIME then
			if connection then
				connection:Disconnect()
			end
			for _, label in labels do
				label:Destroy()
			end
			return
		end
		for number, label in labels do
			-- His gloves now: he can be moving while he holds the pose.
			local hand = FighterScene.fromFeet(scene.home(), height, if number == 1 then UPPER_HAND else LOWER_HAND)
			local direction = if number == 1 then -1 else 1
			local tip: UDim2
			local current = wall
			if current and now >= OPEN_TIME then
				tip = current.Position
					+ UDim2.fromScale(-TIP_BACK * current.Size.X.Scale, direction * TIP_REACH * current.Size.Y.Scale)
			else
				local out = math.min(now / OPEN_TIME, 1) * heightsAcross(STRAP_START)
				tip = hand + UDim2.fromScale(out, 0)
			end
			if now > FOLD_TIME then
				-- The tip zips back along the strap into the glove.
				local back = math.clamp((now - FOLD_TIME) / (HOME_TIME - FOLD_TIME), 0, 1)
				tip = FighterScene.lerp(tip, hand, back * back)
			end
			local strap = straps[number]
			if strap then
				label.ImageTransparency = 0
				label.Position = FighterScene.lerp(hand, tip, 0.5)
				label.Size = UDim2.fromScale(FighterScene.length(holder, hand, tip), strap.size.Y.Scale)
				label.Rotation = FighterScene.angle(holder, hand, tip)
			end
		end
	end)

	-- The shield goes up on every living hero.
	FighterScene.after(holder, SHIELD_TIME, function()
		scene.heal()
		scene.impact(FighterScene.middle(team))
	end)
end

return ElasticWall
