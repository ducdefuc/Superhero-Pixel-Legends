--!strict
-- Dare Demon's Billy Club Ricochet: his radar rings pulse around his head, then he throws his
-- baton, which spins from enemy to enemy along the line, back and forth (each strike a hit, with a
-- slash and a spark), and flies back to his hand. He stays in his place. Pieces: radar, baton,
-- slash, star.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene

local RADAR_TIME = 0.3
-- Seconds the baton takes from one enemy to the next.
local BOUNCE_TIME = 0.12
-- Turns it spins between two enemies, in degrees.
local SPIN = 540
local POSE_TIME = 1.4
-- His head, and his throwing hand in his ultimate pose, in his widths across and heights up.
local HEAD = Vector2.new(0.05, 0.85)
local HAND = Vector2.new(0.6, 0.6)

local Ricochet = {}

function Ricochet.play(scene: Scene)
	local pieces = scene.pieces
	local holder = FighterScene.holder(scene.effectLayer, "Ricochet", 3)
	scene.holdPose(POSE_TIME)
	FighterScene.pop(
		holder,
		"Radar",
		pieces.radar,
		scene.onHero(HEAD),
		0,
		{ from = 0.2, to = 1.3, time = RADAR_TIME * 1.5 }
	)
	local hand = scene.onHero(HAND)
	local from = hand
	local now = RADAR_TIME
	for index, hit in scene.hits do
		local to = hit.spot.center
		FighterScene.throw(holder, "Baton", pieces.baton, from, to, BOUNCE_TIME, now, function()
			if index == 1 then
				scene.impact(to)
			end
			hit.land()
		end, SPIN)
		local at = now + BOUNCE_TIME
		FighterScene.pop(holder, "Slash", pieces.slash, to, at, { from = 0.6, to = 1.1, time = 0.3 })
		FighterScene.pop(holder, "Star", pieces.star, to, at, { time = 0.3, zIndex = 4 })
		from = to
		now = at
	end
	FighterScene.throw(holder, "Baton", pieces.baton, from, hand, BOUNCE_TIME * 1.5, now, function() end, SPIN)
end

return Ricochet
