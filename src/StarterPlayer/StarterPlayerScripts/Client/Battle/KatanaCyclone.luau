--!strict
-- Deathpool's Katana Cyclone: he teleports to the enemies one by one, front to back. Each time he
-- vanishes in a red and white swirl, blinks over in a red streak, pops up beside the next enemy
-- (on the ground or in the air) and slashes it (each a hit), with a big X on the last. Back in his
-- place, green light wells up around him as he heals. Pieces: slash, slash2, x, xWhite, crescent,
-- flash, poof, streak, heal, cross, ring.

local FighterScene = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)

type Scene = FighterScene.Scene
type Spot = FighterScene.Spot

-- He reaches each enemy this long after the one before, and stays this long.
local STEP = 0.24
local STAY = 0.17
-- The slash lands this long after he appears.
local SLASH_DELAY = 0.04
-- Next to each enemy: this share of the way from touching it to standing on it, and on every
-- other one, up in the air this many canvas heights.
local OVERLAP = 0.3
local AIR = 0.07
local HEAL_TIME = 0.7
-- How high the healing cross floats, in canvas heights.
local CROSS_RISE = 0.06

local KatanaCyclone = {}

-- The swirl he vanishes or appears in.
local function poof(holder: Frame, scene: Scene, feet: UDim2, delay: number)
	local pieces = scene.pieces
	FighterScene.pop(holder, "Poof", pieces.poof, feet, delay, { from = 0.4, to = 1.2, time = 0.25, zIndex = 5 })
	FighterScene.pop(
		holder,
		"Flash",
		pieces.flash,
		feet - UDim2.fromScale(0, scene.hero.height * 0.5),
		delay,
		{ from = 0.3, to = 1, time = 0.18, zIndex = 5 }
	)
end

function KatanaCyclone.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "KatanaCyclone", 4)
	local home = scene.home()
	local middle = Vector2.new(0, 0.5)
	local height = scene.hero.height

	-- Front to back.
	local order: { number } = {}
	for index in scene.targets do
		table.insert(order, index)
	end
	table.sort(order, function(a: number, b: number)
		return scene.targets[a].feet.X.Scale < scene.targets[b].feet.X.Scale
	end)
	local slashes = { pieces.slash, pieces.crescent, pieces.slash2, pieces.xWhite }

	poof(holder, scene, home, 0)
	local flyer = FighterScene.flyer(holder, scene.poses.attack, home)
	flyer.frame.Visible = false
	scene.setHidden(true, flyer)

	local from = home
	for step, index in order do
		local spot: Spot = scene.targets[index]
		local at = STEP * (step - 1) + 0.08
		local feet = FighterScene.strikeFeet(scene, spot, OVERLAP)
		if step % 2 == 0 then
			feet -= UDim2.fromScale(0, AIR)
		end
		local last = step == #order
		local previous = from
		from = feet

		-- The blink: a red streak from where he was.
		local streak = pieces.streak
		FighterScene.after(holder, at - 0.04, function()
			if streak then
				local line = FighterScene.stretch(
					holder,
					"Streak",
					streak,
					FighterScene.fromFeet(previous, height, middle),
					FighterScene.fromFeet(feet, height, middle),
					1,
					2
				)
				FighterScene.fade(line, 0.12, 0.02)
			end
		end)
		poof(holder, scene, feet, at)
		FighterScene.after(holder, at, function()
			FighterScene.showPose(flyer, if step % 2 == 0 then scene.poses.ultimate else scene.poses.attack)
			flyer.frame.Position = feet
			flyer.frame.Visible = true
		end)

		-- The slash.
		local piece = if last then pieces.x else slashes[(step - 1) % #slashes + 1]
		FighterScene.pop(
			holder,
			"Slash",
			piece,
			spot.center,
			at + SLASH_DELAY,
			{ from = 0.5, to = if last then 1.25 else 1.1, time = 0.35, rotation = (step % 3 - 1) * 20, zIndex = 4 }
		)
		FighterScene.after(holder, at + SLASH_DELAY, function()
			if step == 1 then
				scene.impact(spot.center)
			end
			for _, hit in FighterScene.hitsOn(scene, index) do
				hit.land()
			end
		end)

		-- Gone again.
		FighterScene.after(holder, at + STAY, function()
			flyer.frame.Visible = false
		end)
		poof(holder, scene, feet, at + STAY)
	end

	-- Back home, healing.
	local back = STEP * (#order - 1) + 0.08 + STAY + 0.1
	poof(holder, scene, home, back)
	FighterScene.after(holder, back, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
		FighterScene.pop(holder, "Heal", pieces.heal, home, 0, { anchor = Vector2.new(0.5, 1), time = HEAL_TIME })
		FighterScene.pop(holder, "Ring", pieces.ring, home, 0, { from = 0.5, to = 1.2, time = HEAL_TIME })
		local cross = pieces.cross
		if cross then
			local plus = FighterScene.image("Cross", cross, 3, holder)
			local above = home - UDim2.fromScale(0, height)
			plus.Position = above
			FighterScene.tween(plus, HEAL_TIME, { Position = above - UDim2.fromScale(0, CROSS_RISE) })
			FighterScene.fade(plus, HEAL_TIME / 2, HEAL_TIME / 2)
		end
		scene.heal()
	end)
	-- If the scene is cut short, he still heals and shows again.
	SceneClock.delay(back + 0.05, function()
		if holder.Parent == nil then
			scene.setHidden(false)
			scene.heal()
		end
	end)
end

return KatanaCyclone
