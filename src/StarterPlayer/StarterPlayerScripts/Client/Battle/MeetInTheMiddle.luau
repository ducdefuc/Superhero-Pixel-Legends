--!strict
-- Arrow Apprentice's Meet in the Middle: a shock arrow over everyone's heads to the enemy at the
-- back and a bomb arrow into the one at the front. The current and the blast run toward each other
-- along the line and meet in the middle.

local FX = require(script.Parent.FighterScene)

local MeetInTheMiddle = {}

local LOB = 0.24
local LOB_TIME = 0.42
local BOMB = 0.54
local BOMB_TIME = 0.2
local MEET = 1.02

-- Sends an arrow from `from` to `to` in an arc `height` canvas heights high, pointing where it flies.
local function lob(h: Frame, piece: FX.Piece, from: UDim2, to: UDim2, height: number, onArrive: () -> ())
	local arrow = FX.image("ShockArrow", piece, 4, h)
	local function at(t: number): UDim2
		return FX.lerp(from, to, t) - UDim2.fromScale(0, height * 4 * t * (1 - t))
	end
	FX.travel(h, LOB_TIME, function(t)
		arrow.Position = at(t)
		arrow.Rotation = FX.angle(h, at(math.max(0, t - 0.03)), at(math.min(1, t + 0.03)))
		if t >= 1 and arrow.Parent then
			arrow:Destroy()
			onArrive()
		end
	end)
end

function MeetInTheMiddle.play(scene: FX.Scene)
	local p = scene.pieces
	local h = FX.holder(scene.effectLayer, "MeetInTheMiddle", 2.8)
	scene.holdPose(1.5)
	local bow = scene.heroFront
	local back, front = scene.hits[1], scene.hits[2]
	local far = back.spot.center
	local near = if front then front.spot.center else far
	local middle = FX.lerp(near, far, 0.5)

	FX.pop(h, "Nock", p.glint, bow, 0.05, { to = 1.2, time = 0.24 })
	FX.pop(h, "String", p.bow, bow, LOB, { from = 0.7, to = 1, time = 0.18 })
	FX.after(h, LOB, function()
		lob(h, p.shock, bow, far, 0.3, function()
			back.land()
			FX.pop(h, "Volt", p.volt, far, 0, { to = 1.15, time = 0.62, zIndex = 5 })
		end)
	end)
	if front then
		FX.pop(h, "String", p.bow, bow, BOMB, { from = 0.7, to = 1, time = 0.18 })
		FX.throw(h, "BombArrow", p.bomb, bow, near, BOMB_TIME, BOMB, function()
			front.land()
			FX.pop(h, "Boom", p.boom, near, 0, { to = 1.1, time = 0.5, zIndex = 5 })
			FX.pop(h, "Smoke", p.smoke, near - UDim2.fromScale(0, 0.1), 0.14, { to = 1.2, time = 0.6 })
		end)
	end
	-- Both ends run to the middle.
	local run = MEET - 0.2
	for i = 0, 3 do
		FX.throw(h, "Current", p.glint, far, middle, 0.17, run + 0.012 * i, function() end, 200)
		FX.throw(h, "Fuse", p.glint, near, middle, 0.17, run + 0.012 * i, function() end, -200)
	end
	FX.pop(h, "Meet", p.meet, middle, MEET, { from = 0.25, to = 1.18, time = 0.85, zIndex = 6 })
	FX.after(h, MEET, function()
		scene.impact(middle)
	end)
	for i = 3, #scene.hits do
		local hit = scene.hits[i]
		local t = MEET + 0.02 + math.abs(hit.spot.center.X.Scale - middle.X.Scale) * 0.55
		FX.after(h, t, hit.land)
		FX.pop(h, "Hit", p.glint, hit.spot.center, t, { from = 0.8, to = 2, time = 0.3, zIndex = 7 })
	end
	for i = -1, 1 do
		FX.pop(
			h,
			"Smoke",
			p.smoke,
			middle + UDim2.fromScale(0.055 * i, -0.13 + 0.03 * math.abs(i)),
			MEET + 0.32 + 0.06 * math.abs(i),
			{ from = 0.6, to = 1.5, time = 0.7 }
		)
	end
end

return MeetInTheMiddle
