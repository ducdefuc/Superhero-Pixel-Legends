--!strict
-- Death Monger's Blade Volley: he leaps high up close to the enemies, a gold streak behind him,
-- and from the top of the leap flings a volley of blades down at them one after another, daggers and
-- spears in turn. Each trails gold and bursts on its enemy, and the last lands with a big ring of
-- light. It's always a full volley: when fewer enemies are left than there are hits (they stop
-- once all are down), the blades are shared out among the hits, each landing with the last blade
-- thrown at its enemy. Then he drops back to his place. Pieces: dagger, spear, trail, streak, burst, ring, flash,
-- swoosh.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

-- The top of his leap: in front of the front enemy, this share of the way from touching it to
-- standing on it (less than 0 leaves a gap), and this many canvas heights up.
local LEAP_OVERLAP = -0.4
local LEAP_HEIGHT = 0.2
local LEAP_TIME = 0.3
-- He sinks this far (canvas heights) while he throws.
local HANG_SINK = 0.03
local THROW_GAP = 0.08
-- He throws at least this many blades.
local BLADES = 8
local FLY_TIME = 0.15
-- The trail follows its blade this long after.
local TRAIL_LAG = 0.025
local RETURN_TIME = 0.35
local RETURN_HEIGHT = 0.05
-- His throwing hand in his ultimate pose, in his heights from his feet.
local HAND = Vector2.new(0.32, 0.5)

local DaggerVolley = {}

function DaggerVolley.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "DaggerVolley", 3)
	local height = scene.hero.height
	local random = Random.new()

	local front = scene.targets[1]
	for _, spot in scene.targets do
		if spot.feet.X.Scale < front.feet.X.Scale then
			front = spot
		end
	end
	local home = scene.home()
	local top = FighterScene.strikeFeet(scene, front, LEAP_OVERLAP) - UDim2.fromScale(0, LEAP_HEIGHT)
	local hits = scene.hits
	local throws = math.max(#hits, BLADES)
	local hang = throws * THROW_GAP
	-- The hit the blade belongs to.
	local function hitOf(throw: number): number
		return math.ceil(throw * #hits / throws)
	end
	local sunk = top + UDim2.fromScale(0, HANG_SINK)

	-- The leap, with a gold streak behind him and a burst where he left the ground.
	local flyer = FighterScene.flyer(holder, scene.poses.ultimate, home)
	scene.setHidden(true, flyer)
	FighterScene.tween(flyer.frame, LEAP_TIME, { Position = top }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	FighterScene.tweenLater(LEAP_TIME, flyer.frame, hang, { Position = sunk }, Enum.EasingStyle.Linear)
	FighterScene.pop(
		holder,
		"Burst",
		pieces.burst,
		home,
		0,
		{ from = 0.3, to = 0.8, time = 0.3, anchor = Vector2.new(0.5, 1), zIndex = 2 }
	)
	local streak = pieces.streak
	if streak then
		local middle = Vector2.new(0, 0.5)
		FighterScene.after(holder, LEAP_TIME * 0.4, function()
			local line = FighterScene.stretch(
				holder,
				"Streak",
				streak,
				FighterScene.fromFeet(home, height, middle),
				FighterScene.fromFeet(top, height, middle),
				1,
				2
			)
			FighterScene.fade(line, 0.25, 0.05)
		end)
	end

	-- The blades, from his hand as he sinks.
	for index = 1, throws do
		local delay = LEAP_TIME + (index - 1) * THROW_GAP
		local feet = FighterScene.lerp(top, sunk, (delay - LEAP_TIME) / math.max(hang, 0.001))
		local hand = FighterScene.fromFeet(feet, height, HAND)
		local hit = hits[hitOf(index)]
		local spot = if hit then hit.spot else front
		local target = spot.center
			+ UDim2.fromScale(random:NextNumber(-0.25, 0.25) * spot.width, random:NextNumber(-0.2, 0.2) * spot.height)
		local blade = if index % 2 == 1 then pieces.dagger else pieces.spear
		local last = index == throws
		-- The hit lands with the last blade thrown at its enemy.
		local lands = hit ~= nil and (last or hitOf(index + 1) ~= hitOf(index))
		FighterScene.pop(holder, "Flash", pieces.flash, hand, delay, { from = 0.4, to = 1, time = 0.15, zIndex = 5 })
		FighterScene.pop(
			holder,
			"Swoosh",
			pieces.swoosh,
			hand,
			delay,
			{ from = 0.6, to = 1, time = 0.18, rotation = FighterScene.angle(holder, hand, target) + 30, zIndex = 4 }
		)
		FighterScene.throw(holder, "Trail", pieces.trail, hand, target, FLY_TIME, delay + TRAIL_LAG, function() end)
		FighterScene.throw(holder, "Blade", blade, hand, target, FLY_TIME, delay, function()
			if lands and hit then
				hit.land()
			end
			FighterScene.pop(holder, "Burst", pieces.burst, target, 0, { from = 0.4, to = 1.1, time = 0.3, zIndex = 5 })
			if last then
				scene.impact(target)
				FighterScene.pop(
					holder,
					"Ring",
					pieces.ring,
					target,
					0,
					{ from = 0.3, to = 1.2, time = 0.5, zIndex = 4 }
				)
			end
		end)
	end

	-- He drops back home.
	local landed = LEAP_TIME + hang + FLY_TIME
	FighterScene.after(holder, landed, function()
		FighterScene.showPose(flyer, scene.poses.idle)
		FighterScene.hop(flyer, scene.home(), RETURN_TIME, RETURN_HEIGHT)
	end)
	FighterScene.after(holder, landed + RETURN_TIME, function()
		flyer.frame:Destroy()
		scene.setHidden(false)
	end)
end

return DaggerVolley
