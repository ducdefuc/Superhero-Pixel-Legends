--!strict
-- Akoya's Spear Storm (designed by Codex, batch 4): in her low spear guard (her ultimate pose) a
-- glint runs up the spear and gold light gathers under her heel. She steps into reach and fights a
-- quick exchange: two measured thrusts, then three fast jabs (low, level, high), each its own hit,
-- and each contact leaves a gold blade behind her grip, so a five-blade fan opens behind her. She
-- braces, the fan folds into one gold line, and she drives the sixth thrust, the finisher, through
-- the enemy (the impact), a gold bloom behind it. The line goes dark at her grip and she hops home.
-- If the front enemy falls, she steps on to the next one. Pieces: glint, heelWake, spoke, jab,
-- risingJab, fallingJab, spark, finisher, bloom.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

-- When each hit lands; with fewer hits, the last one is the finisher at its own time here.
local HIT_TIMES = { 0.68, 0.84, 1.04, 1.18, 1.32, 1.62 }
-- Each thrust's piece, how high on the enemy it lands (its heights from its feet) and where its
-- tip is on the piece.
local STRIKES = {
	{ piece = "jab", level = 0.5, tip = Vector2.new(0.92, 0.5) },
	{ piece = "risingJab", level = 0.65, tip = Vector2.new(0.95, 0.06) },
	{ piece = "fallingJab", level = 0.35, tip = Vector2.new(0.95, 0.94) },
	{ piece = "jab", level = 0.5, tip = Vector2.new(0.92, 0.5) },
	{ piece = "risingJab", level = 0.65, tip = Vector2.new(0.95, 0.06) },
}
-- The fan's blades, one per thrust before the finisher, in degrees (they point back from her grip).
local SPOKE_ANGLES = { -44, -22, 0, 22, 44 }
-- Her grip and the spear's tip in her ultimate pose, and her rear heel, in her heights from her feet.
local GRIP = Vector2.new(0.12, 0.42)
local SPEAR_TIP = Vector2.new(0.62, 0.1)
local HEEL = Vector2.new(-0.3, 0.02)
local CHARGE_TIME = 0.36
local STEP_AT = 0.36
local STEP_HEIGHT = 0.06
-- She stops this share of the way from touching the enemy to standing on it.
local OVERLAP = 0.2
local THRUST_TIME = 0.14
local THRUST_SLIDE = 0.03
-- After each contact she draws back this share of her width, and comes forward again.
local RECOIL = 0.06
local FOLD_TIME = 0.12
local FOLD_LEAD = 0.18
local HOME_TIME = 0.32

local SpearStorm = {}

-- One gold blade of the fan, turning about its bright right end at `grip`.
local function spoke(fan: Frame, piece: Piece, grip: UDim2, angle: number): Frame
	-- A frame twice the blade's length centred on the grip, the blade in its left half, so turning
	-- the frame turns the blade about the grip.
	local pivot = Instance.new("Frame")
	pivot.Name = "Spoke"
	pivot.BackgroundTransparency = 1
	pivot.AnchorPoint = Vector2.new(0.5, 0.5)
	pivot.Position = grip
	pivot.Size = UDim2.fromScale(piece.size.X.Scale * 2, piece.size.Y.Scale)
	pivot.Rotation = angle
	pivot.ZIndex = 2
	pivot.Parent = fan
	local blade = FighterScene.image("Blade", piece, 2, pivot)
	blade.AnchorPoint = Vector2.zero
	blade.Position = UDim2.fromScale(0, 0)
	blade.Size = UDim2.fromScale(0.5, 1)
	FighterScene.grow(blade, 0.3, 1, 0.1)
	return pivot
end

function SpearStorm.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "SpearStorm", 3.5)
	local ground = FighterScene.holder(scene.groundLayer, "SpearStormGround", 3.5)
	local home = scene.home()
	local height = scene.hero.height
	local hits = scene.hits
	local count = #hits
	if count == 0 then
		return
	end
	local times = table.clone(HIT_TIMES)
	-- More hits than the rule gives today: each comes a beat after the last.
	for number = #times + 1, count do
		times[number] = times[number - 1] + 0.14
	end
	local finish = times[count]

	-- The guard: a glint runs up the spear, gold gathers under her heel.
	scene.holdPose(CHARGE_TIME + 0.05)
	FighterScene.throw(
		holder,
		"Glint",
		pieces.glint,
		FighterScene.fromFeet(home, height, GRIP),
		FighterScene.fromFeet(home, height, SPEAR_TIP),
		0.25,
		0.04,
		function() end,
		180
	)
	FighterScene.pop(holder, "TipGlint", pieces.glint, FighterScene.fromFeet(home, height, SPEAR_TIP), 0.29, {
		from = 0.5,
		to = 1.6,
		time = 0.2,
		zIndex = 5,
	})
	FighterScene.pop(ground, "Gather", pieces.heelWake, FighterScene.fromFeet(home, height, HEEL), 0.05, {
		from = 0.3,
		to = 0.8,
		time = 0.4,
	})

	-- Where she stands to strike each enemy.
	local function reach(spot: Spot): UDim2
		return FighterScene.strikeFeet(scene, spot, OVERLAP)
	end
	local first = reach(hits[1].spot)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	flyer.frame.Visible = false
	-- The fan follows her grip: it moves with her by how far she is from her first place.
	local fan = Instance.new("Frame")
	fan.Name = "Fan"
	fan.BackgroundTransparency = 1
	fan.Size = UDim2.fromScale(1, 1)
	fan.ZIndex = 2
	fan.Parent = holder
	local grip = FighterScene.fromFeet(first, height, GRIP)
	local function moveTo(feet: UDim2, duration: number)
		FighterScene.tween(flyer.frame, duration, { Position = feet }, Enum.EasingStyle.Quad)
		FighterScene.tween(
			fan,
			duration,
			{ Position = UDim2.fromScale(feet.X.Scale - first.X.Scale, feet.Y.Scale - first.Y.Scale) },
			Enum.EasingStyle.Quad
		)
	end

	-- The step into reach, the gold scrape sliding back off her heel.
	FighterScene.after(holder, STEP_AT, function()
		scene.setHidden(true)
		flyer.frame.Visible = true
		FighterScene.hop(flyer, first, times[1] - 0.05 - STEP_AT, height * STEP_HEIGHT)
		local scrape = pieces.heelWake
		if scrape then
			local wake = FighterScene.image("HeelWake", scrape, 2, ground)
			local from = FighterScene.fromFeet(first, height, HEEL)
			wake.Position = from
			FighterScene.tween(wake, 0.35, { Position = from - UDim2.fromScale(0.04, 0) })
			FighterScene.fade(wake, 0.25, 0.1)
			SceneClock.delay(0.36, wake.Destroy, wake)
		end
	end)

	-- The exchange.
	local spokes: { Frame } = {}
	local where = first
	for number, hit in hits do
		local at = times[number]
		local last = number == count
		local spot = hit.spot
		local feet = reach(spot)
		-- A new enemy: she steps on to it.
		if feet ~= where then
			local previous = times[number - 1] or at
			local step = math.max(0.06, at - 0.05 - (previous + 0.02))
			FighterScene.after(holder, previous + 0.02, function()
				FighterScene.showPose(flyer, scene.poses.ultimate)
				moveTo(feet, step)
			end)
			where = feet
		end

		if not last then
			local strike = STRIKES[(number - 1) % #STRIKES + 1]
			local piece = pieces[strike.piece]
			local point = FighterScene.on(spot, Vector2.new(-0.1, strike.level))
			FighterScene.after(holder, at - THRUST_TIME * 0.6, function()
				FighterScene.showPose(flyer, scene.poses.ultimate)
			end)
			FighterScene.after(holder, at - THRUST_TIME * 0.4, function()
				FighterScene.showPose(flyer, scene.poses.attack)
				if piece then
					local thrust = FighterScene.image("Thrust", piece, 4, holder)
					thrust.AnchorPoint = strike.tip
					thrust.Position = point - UDim2.fromScale(THRUST_SLIDE, 0)
					FighterScene.tween(thrust, THRUST_TIME * 0.4, { Position = point })
					FighterScene.fade(thrust, THRUST_TIME / 2, THRUST_TIME / 2)
					SceneClock.delay(THRUST_TIME, thrust.Destroy, thrust)
				end
			end)
			FighterScene.after(holder, at, function()
				hit.land()
				-- She draws back a touch.
				FighterScene.tween(flyer.picture, 0.05, { Position = UDim2.fromScale(-RECOIL, 0) })
				FighterScene.tweenLater(0.05, flyer.picture, 0.06, { Position = UDim2.fromScale(0, 0) })
				local blade = pieces.spoke
				local angle = SPOKE_ANGLES[(number - 1) % #SPOKE_ANGLES + 1]
				if blade then
					table.insert(spokes, spoke(fan, blade, grip, angle))
				end
			end)
			FighterScene.pop(
				holder,
				"Spark",
				pieces.spark,
				point,
				at,
				{ from = 0.5, to = 1.3, time = 0.22, zIndex = 5 }
			)
		else
			-- The finisher: brace, fold the fan into one line, drive it home.
			local point = spot.center
			FighterScene.after(holder, at - FOLD_LEAD, function()
				FighterScene.showPose(flyer, scene.poses.ultimate)
				for _, pivot in spokes do
					FighterScene.tween(pivot, FOLD_TIME, { Rotation = 0 }, Enum.EasingStyle.Back)
				end
			end)
			FighterScene.after(holder, at - THRUST_TIME * 0.4, function()
				FighterScene.showPose(flyer, scene.poses.attack)
				FighterScene.tween(
					flyer.picture,
					THRUST_TIME * 0.4,
					{ Position = UDim2.fromScale(RECOIL * 1.5, 0) },
					Enum.EasingStyle.Quad
				)
				local piece = pieces.finisher
				if piece then
					local thrust = FighterScene.image("Finisher", piece, 4, holder)
					thrust.AnchorPoint = Vector2.new(0.92, 0.5)
					thrust.Position = point - UDim2.fromScale(THRUST_SLIDE * 2, 0)
					FighterScene.tween(thrust, THRUST_TIME * 0.4, { Position = point })
					FighterScene.fade(thrust, 0.2, 0.22)
					SceneClock.delay(0.45, thrust.Destroy, thrust)
				end
			end)
			FighterScene.after(holder, at, function()
				hit.land()
				scene.impact(point)
			end)
			FighterScene.pop(
				holder,
				"Bloom",
				pieces.bloom,
				FighterScene.on(spot, Vector2.new(0.35, 0.5)),
				at,
				{ from = 0.3, to = 1.25, time = 0.5, zIndex = 1 }
			)
			FighterScene.pop(
				ground,
				"Scrape",
				pieces.heelWake,
				FighterScene.fromFeet(feet, height, HEEL),
				at,
				{ from = 0.6, to = 1.1, time = 0.4 }
			)
		end
	end

	-- She draws the spear back to guard, the gold line goes dark at her grip, and she hops home.
	local back = math.max(1.06, finish + 0.16)
	FighterScene.after(holder, back, function()
		FighterScene.showPose(flyer, scene.poses.ultimate)
		FighterScene.tween(flyer.picture, 0.08, { Position = UDim2.fromScale(0, 0) })
		for _, pivot in spokes do
			FighterScene.tween(pivot, 0.15, { Size = UDim2.fromScale(0, pivot.Size.Y.Scale) }, Enum.EasingStyle.Quad)
			for _, blade in pivot:GetChildren() do
				if blade:IsA("ImageLabel") then
					FighterScene.fade(blade, 0.15, 0)
				end
			end
		end
	end)
	FighterScene.after(holder, back + 0.15, function()
		FighterScene.hop(flyer, home, HOME_TIME, height * 0.12)
	end)
	FighterScene.after(holder, back + 0.15 + HOME_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
		scene.holdPose(0.25)
	end)
	-- If the scene is cut short, she still shows again.
	SceneClock.delay(back + 0.2 + HOME_TIME, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)
end

return SpearStorm
