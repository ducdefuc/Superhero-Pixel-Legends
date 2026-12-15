-- RD9. Run in Studio Edit mode. Only needs the frame functions and sprite metadata.
local Frames = require(game.StarterPlayer.StarterPlayerScripts.Client.Battle.Bosses.RaidFrames)
local enemies = require(game.ReplicatedStorage.Features.Sprites.SpriteSheets).enemies

local boss = { x = 1370, y = 585, h = 310 }
local hand = { x = 1280, y = 590, h = 0 }
local team = {
	{ x = 690, y = 760, h = 180, burned = true },
	{ x = 445, y = 632, h = 175 },
	{ x = 555, y = 755, h = 183 },
	{ x = 315, y = 615, h = 190, burned = true },
}
local god = enemies.RaidDeceptiveGod.ultimateEffects
local robot = enemies.RaidMadRobot.ultimateEffects
local active = god
local seen = {}
local function draw(key, x, y, h, _, angle, opacity, width)
	assert(key == "idle" or active[key], "Missing raid effect " .. key)
	assert(math.abs(x) < 10000 and math.abs(y) < 10000 and h >= 0 and h < 10000, key)
	assert(not angle or math.abs(angle) < 10000, key)
	assert(not width or width >= 0, key)
	assert(not opacity or (opacity >= -0.00001 and opacity <= 1.00001), key)
	if h > 0 and (opacity or 1) > 0 then
		seen[key] = (seen[key] or 0) + 1
	end
end

-- Check that each contact actually draws its impact on that hero. Use
-- mixed rows so the beam has to hit in a different order than the rift.
local lo, hi = Frames.beamAngles(hand, team)
assert(
	Frames.beamTime(hand, team[2], lo, hi) < Frames.beamTime(hand, team[1], lo, hi),
	"Beam should follow angle, independent of team order"
)
for i, target in team do
	local function atTarget(key, x, y, ...)
		if key == "star" or key == "burstBig" then
			assert(x == target.x and y == target.y, "Beam burst missed the target center")
		end
		draw(key, x, y, ...)
	end
	active = god
	local t = Frames.riftTime(i)
	assert(t > Frames.riftTime(i - 1) and t + 0.5 <= 1.76, "Rift strikes must be staggered and finish inside the scene")
	table.clear(seen)
	Frames.rift(draw, t, boss, team, false)
	assert(seen.star == i, "Wrong number of rift impacts")
	active = robot
	local contact = Frames.beamTime(hand, target, lo, hi)
	assert(contact > 1.055 and contact < 1.42, "Beam contact outside the thick sweep")
	table.clear(seen)
	Frames.beam(atTarget, contact - 0.001, boss, hand, { target }, lo, hi, false)
	assert(not seen.burstBig, "Beam burst arrived early")
	Frames.beam(atTarget, contact, boss, hand, { target }, lo, hi, false)
	assert(seen.burstBig == 1 and seen.beamThick, "Expected one burst at beam contact")
	assert((seen.brackets ~= nil) == (target.burned == true), "Shield brackets did not match burn state")
end

table.clear(seen)
for frame = 0, 120 do
	local t = frame / 60
	active = god
	Frames.rift(draw, t, boss, team, true)
	Frames.split(draw, t, boss, team)
	active = robot
	Frames.beam(draw, t, boss, hand, team, lo, hi, true)
	Frames.overload(draw, t, boss)
end
for _, key in { "copySwing", "copyFade2", "question", "beamThin", "twinOrbs", "vent", "shards" } do
	assert(seen[key], key)
end
assert(
	robot.reticle and robot.forkBeam and robot.twinBeams and god.rippleLeft and god.rippleRight,
	"Missing reticle, bolt or snapback sprites"
)
return "RD9 timing, transitions and sprites passed"
