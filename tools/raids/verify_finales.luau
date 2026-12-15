-- RD10. Run in Studio Edit mode. Uses only sprite metadata and the frame functions.
local F = require(game.StarterPlayer.StarterPlayerScripts.Client.Battle.Bosses.RaidFinaleFrames)
local enemies = require(game.ReplicatedStorage.Features.Sprites.SpriteSheets).enemies
local stones = require(game.ReplicatedStorage.Features.Raids.RaidsConfig).KITS.STONES
local boss = { x = 1344, y = 595, h = 308 }
local ring = { x = 530, y = 420, h = 417 }
local team = {
	{ x = 330, y = 774, h = 180 },
	{ x = 710, y = 652, h = 182 },
	{ x = 460, y = 664, h = 165 },
	{
		x = 586,
		y = 778,
		h = 180,
	},
}
local art = enemies.RaidGauntletTitan.ultimateEffects
local seen = {}
local function draw(key, x, y, h, _, angle, opacity, width)
	assert(art[key], "Missing effect " .. key)
	assert(math.abs(x) < 10000 and math.abs(y) < 10000 and h >= 0 and h < 10000, key)
	assert(not angle or math.abs(angle) < 10000, key)
	assert(not width or width >= 0, key)
	assert(not opacity or (opacity >= -0.00001 and opacity <= 1.00001), key)
	if h > 0 and (opacity or 1) > 0.001 then
		seen[key] = (seen[key] or 0) + 1
	end
end
for _, t in { 0, 0.28, 0.59, 1.3, 3, 7 } do
	table.clear(seen)
	F.charge(draw, t, boss, ring, stones)
	assert(not seen.nova, "Ruin fired without its cue")
	if t >= 1.3 then
		assert(seen.stoneRing and seen.pinwheel, "No armed warning")
		for _, stone in stones do
			assert(seen["stone" .. stone] == 1, stone)
		end
	end
end
F.ruin(draw, 0.08, ring, { team[2], team[4] })
assert(seen.nova == 2, "Only heroes present at the burst should get a nova")
F.snap(draw, 0.15, boss)
F.dust(draw, 0.56, team[1])
assert(seen.slashRing and seen.dust, "Snap particles missing")
for row = 1, F.rows do
	for col = 1, F.columns do
		local dx, dy, angle, alpha = F.tile(0, col, row)
		assert(dx == 0 and dy == 0 and angle == 0 and alpha == 1, "Dust did not reform")
		local _, _, _, gone = F.tile(1.24, col, row)
		assert(gone == 0, "A fragment remained visible")
	end
end
table.clear(seen)
art = enemies.RaidDrDemise.ultimateEffects
local field = F.field(team)
assert(
	F.contact(field, team[2]) < F.contact(field, team[4]) and F.contact(field, team[3]) < F.contact(field, team[1]),
	"Strike order must follow horizontal position"
)
for n = 1, 4 do
	local group = { table.unpack(team, 1, n) }
	local area = F.field(group)
	for _, p in group do
		local t = F.contact(area, p)
		local count = 0
		local function check(key, x, y, ...)
			if key == "starburst" and x == p.x and y == p.y then
				count += 1
			end
			draw(key, x, y, ...)
		end
		F.dominion(check, t - 0.001, boss, group, area, false)
		assert(count == 0, "Early pillar hit")
		F.dominion(check, t, boss, group, area, false)
		assert(count == 1, "Missed pillar hit")
	end
end
for j = 0, 120 do
	F.dominion(draw, j / 60, boss, team, field, true)
	F.unleashed(draw, j / 60, boss)
end
assert(seen.pillarA and seen.pillarB and seen.pillarC, "Missing lightning")
assert(art.crown and art.hexRune and art.sigilBurst and art.runeSmall, "Missing persistent effect")
return "RD10 timings, dust and sprites passed"
