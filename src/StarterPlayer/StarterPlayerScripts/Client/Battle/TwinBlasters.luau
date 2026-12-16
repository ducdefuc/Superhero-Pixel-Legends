--!strict
-- Galaxy Lord's Twin Blasters (designed by Codex, batch 7): boots planted, both blasters aimed, a
-- blue light gathers at the upper barrel and an amber one at the lower, then both tighten into the
-- guns. He fires three quick pairs, the pose kicking back with every shot. The upper gun's blue bolt
-- climbs into a high lane over the team's heads and hooks down into the front enemy's shoulder, a
-- blue splash spraying up; the lower gun's amber slug runs low along the floor under the team's
-- boots and hooks up into its ribs, sparks kicking down and a blue ripple spreading on the floor.
-- The last slug is bigger, kicks harder and bursts in a plasma bloom (the impact). Smoke slips back
-- from the lower barrel as he lowers the guns. Each shot lands on its own hit's enemy (the front
-- one, or the next if it falls). Pieces: pin, muzzle, jet, shot, slug, contact, spark, bloom,
-- ripple, smoke.

local BattleLayout = require(script.Parent.BattleLayout)
local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot
type Piece = FighterScene.Piece

-- The two muzzles in his ultimate pose (his widths across, heights up).
local UPPER = Vector2.new(0.62, 0.72)
local LOWER = Vector2.new(0.45, 0.5)
-- When each shot fires (upper, lower, upper...) and how long it flies: the first part peels it into
-- its lane, the second carries it past the team, the last hooks it into the enemy.
local FIRE_TIMES = { 0.36, 0.48, 0.82, 0.94, 1.28, 1.4 }
local FLIGHT = { 0.07, 0.13, 0.1 }
local FLIGHT_TIME = 0.3
-- The lanes clear the team's highest head and lowest boot by these (hero heights), and end this
-- far in front of the enemy.
local HIGH_CLEAR = 0.22
local LOW_CLEAR = 0.2
local HOOK = 0.9
-- The low lane stays this far above the hero bar (hero heights): about half the slug's height.
local BAR_GAP = 0.13
-- Where the shots strike the enemy (its heights across toward the hero, and up).
local SHOULDER = Vector2.new(-0.15, 0.75)
local RIBS = Vector2.new(-0.1, 0.45)
-- The recoil: degrees back, then settling.
local KICK = 3
local LAST_KICK = 5
local SETTLE = 0.09
-- Sizes against the pieces' own.
local CHARGE_JET = 0.22 / 0.48
local SLUG = 0.76 / 1.08
-- The ripple is the arc pair laid flat: its width and height (hero heights), and the last one's.
local RIPPLE = Vector2.new(1.1, 0.22)
local LAST_RIPPLE = Vector2.new(1.6, 0.32)
local DONE_TIME = 2.16
local ASPECT = BattleLayout.ASPECT

local TwinBlasters = {}

-- A point on `spot`, `at` its heights across (forward is plus) and up.
local function onSpot(spot: Spot, at: Vector2): UDim2
	return FighterScene.fromFeet(spot.feet, spot.height, at)
end

-- Sends `piece` (pointing right, `turn` degrees more) along `points` on `holder`, reaching
-- points[k] at times[k], turned along each leg; gone at the end.
local function run(holder: Frame, piece: Piece?, points: { UDim2 }, times: { number }, scale: number, turn: number)
	if piece == nil or #points < 2 then
		return
	end
	FighterScene.after(holder, times[1], function()
		local label = FighterScene.image("Shot", piece, 4, holder)
		label.Position = points[1]
		label.Size = UDim2.fromScale(piece.size.X.Scale * scale, piece.size.Y.Scale * scale)
		for leg = 1, #points - 1 do
			SceneClock.delay(times[leg] - times[1], function()
				if label.Parent then
					label.Rotation = FighterScene.angle(holder, points[leg], points[leg + 1]) + turn
					FighterScene.tween(
						label,
						times[leg + 1] - times[leg],
						{ Position = points[leg + 1] },
						Enum.EasingStyle.Linear
					)
				end
			end)
		end
		SceneClock.delay(times[#times] - times[1], label.Destroy, label)
	end)
end

function TwinBlasters.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "TwinBlasters", DONE_TIME + 0.3)
	local ground = FighterScene.holder(scene.groundLayer, "TwinBlastersLow", DONE_TIME + 0.3)
	local height = scene.hero.height
	local home = scene.home()
	local muzzles = { scene.onHero(UPPER), scene.onHero(LOWER) }
	local count = math.min(#scene.hits, #FIRE_TIMES)
	local lastHit = if count > 0 then FIRE_TIMES[count] + FLIGHT_TIME else 0.5

	-- His stance, as a copy of him that can kick back.
	scene.setHidden(true)
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	local back = lastHit + 0.3
	FighterScene.after(holder, back, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
	SceneClock.delay(back + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
		end
	end)

	-- The charge: blue at the upper barrel, amber at the lower, tightening into the guns.
	local pin, jet = pieces.pin, pieces.jet
	if pin then
		FighterScene.after(holder, 0.08, function()
			local label = FighterScene.image("Charge", pin, 5, holder)
			label.Position = muzzles[1]
			FighterScene.grow(label, 0.3, 1.6, 0.16, Enum.EasingStyle.Back)
			FighterScene.tweenLater(0.18, label, 0.1, { ImageTransparency = 1 })
			SceneClock.delay(0.28, label.Destroy, label)
		end)
	end
	if jet then
		FighterScene.after(holder, 0.19, function()
			local label = FighterScene.image("Charge", jet, 5, holder)
			label.Position = muzzles[2]
			label.Rotation = -90
			label.Size = UDim2.fromScale(jet.size.X.Scale * CHARGE_JET, jet.size.Y.Scale * CHARGE_JET)
			FighterScene.grow(label, 0.3, 1, 0.1)
			FighterScene.tweenLater(0.1, label, 0.07, { ImageTransparency = 1 })
			SceneClock.delay(0.17, label.Destroy, label)
		end)
	end

	-- The lanes: over the highest head and under the lowest boot.
	local top, bottom = home.Y.Scale - height, home.Y.Scale
	for _, spot in scene.team do
		top = math.min(top, spot.feet.Y.Scale - spot.height)
		bottom = math.max(bottom, spot.feet.Y.Scale)
	end
	local highLane = top - HIGH_CLEAR * height
	-- The front row stands just above the hero bar, so the low lane keeps clear of the bar (the slug's
	-- half height over it) rather than running under it.
	local floorLimit = 1 - BattleLayout.CARD_BAR_HEIGHT - BAR_GAP * height
	local lowLane = math.min(bottom + LOW_CLEAR * height, floorLimit)

	for k = 1, count do
		local hit = scene.hits[k]
		local spot = hit.spot
		local fire = FIRE_TIMES[k]
		local arrive = fire + FLIGHT_TIME
		local upper = k % 2 == 1
		local last = k == count
		local muzzle = muzzles[if upper then 1 else 2]
		local contact = onSpot(spot, if upper then SHOULDER else RIBS)
		local lane = if upper then highLane else lowLane
		local laneStart = UDim2.fromScale(muzzle.X.Scale + 0.35 * height / ASPECT, lane)
		local laneEnd = UDim2.fromScale(spot.feet.X.Scale - HOOK * height / ASPECT, lane)
		local times = { fire, fire + FLIGHT[1], fire + FLIGHT[1] + FLIGHT[2], arrive }
		-- An enemy already up against the team: no lane to run, the shot flies straight in.
		local close = laneEnd.X.Scale <= laneStart.X.Scale
		if close then
			laneStart = FighterScene.lerp(muzzle, contact, 1 / 3)
			laneEnd = FighterScene.lerp(muzzle, contact, 2 / 3)
			times = { fire, fire + FLIGHT_TIME / 3, fire + FLIGHT_TIME * 2 / 3, arrive }
		end

		-- The recoil.
		local kick = if last then LAST_KICK else KICK
		FighterScene.after(holder, fire, function()
			FighterScene.tween(flyer.frame, 0.03, { Rotation = -kick })
			FighterScene.tweenLater(0.03, flyer.frame, SETTLE, { Rotation = 0 }, Enum.EasingStyle.Back)
		end)

		-- The muzzle flash, turned toward the lane.
		local aim = FighterScene.angle(holder, muzzle, laneStart)
		if upper then
			FighterScene.pop(holder, "Muzzle", pieces.muzzle, muzzle, fire, {
				from = 0.5,
				time = 0.14,
				zIndex = 5,
				rotation = aim,
				anchor = Vector2.new(0.1, 0.5),
			})
			run(holder, pieces.shot, { muzzle, laneStart, laneEnd, contact }, times, 1, 0)
		else
			FighterScene.pop(holder, "Muzzle", pieces.jet, muzzle, fire, {
				from = 0.5,
				time = 0.14,
				zIndex = 5,
				rotation = aim - 90,
			})
			local scale = if last then 1 else SLUG
			-- Low under the team on the floor, then up into the enemy.
			run(
				if close then holder else ground,
				pieces.slug,
				{ muzzle, laneStart, laneEnd },
				{ times[1], times[2], times[3] },
				scale,
				0
			)
			run(holder, pieces.slug, { laneEnd, contact }, { times[3], times[4] }, scale, 0)
		end

		-- The contact.
		FighterScene.after(holder, arrive, function()
			hit.land()
			if last then
				scene.impact(contact)
			end
		end)
		if upper then
			FighterScene.pop(holder, "Splash", pieces.contact, contact, arrive, {
				from = 0.4,
				time = 0.3,
				zIndex = 5,
				rotation = -30,
			})
		else
			for n, lean in { -25, 20 } do
				local spark = pieces.spark
				if spark then
					FighterScene.after(holder, arrive, function()
						local label = FighterScene.image("Spark", spark, 5, holder)
						label.Position = contact
						label.Rotation = lean
						local drop = onSpot(spot, Vector2.new(RIBS.X + (n - 1.5) * 0.3, 0.12))
						FighterScene.tween(
							label,
							0.22,
							{ Position = drop },
							Enum.EasingStyle.Quad,
							Enum.EasingDirection.In
						)
						FighterScene.tweenLater(0.14, label, 0.08, { ImageTransparency = 1 })
						SceneClock.delay(0.22, label.Destroy, label)
					end)
				end
			end
			if last then
				FighterScene.pop(holder, "Bloom", pieces.bloom, contact, arrive, {
					from = 0.3,
					time = 0.5,
					zIndex = 5,
				})
			end
			local ripple = pieces.ripple
			if ripple then
				local size = if last then LAST_RIPPLE else RIPPLE
				FighterScene.after(ground, arrive, function()
					local label = FighterScene.image("Ripple", ripple, 1, ground)
					label.Position = onSpot(spot, Vector2.new(0, 0.02))
					local wide = FighterScene.fromFeet(UDim2.new(), height, Vector2.new(size.X, size.Y))
					label.Size = UDim2.fromScale(wide.X.Scale, -wide.Y.Scale)
					FighterScene.grow(label, 0.4, 1, 0.25)
					FighterScene.tweenLater(0.15, label, 0.25, { ImageTransparency = 1 })
					SceneClock.delay(0.4, label.Destroy, label)
				end)
			end
		end
	end

	-- Smoke slips back from the lower barrel.
	local smoke = pieces.smoke
	if smoke then
		FighterScene.after(holder, lastHit + 0.06, function()
			local label = FighterScene.image("Smoke", smoke, 4, holder)
			label.Position = muzzles[2]
			label.ImageTransparency = 0.2
			FighterScene.grow(label, 0.4, 1.2, 0.3)
			FighterScene.tween(label, 0.4, {
				Position = UDim2.fromScale(
					muzzles[2].X.Scale - 0.3 * height / ASPECT,
					muzzles[2].Y.Scale - 0.2 * height
				),
				ImageTransparency = 1,
			}, Enum.EasingStyle.Sine)
			SceneClock.delay(0.4, label.Destroy, label)
		end)
	end
	FighterScene.after(holder, lastHit, function()
		FighterScene.landAll(scene)
	end)
end

return TwinBlasters
