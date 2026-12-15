--!strict
-- The raid sheets are measured on the 1920 x 1080 battle canvas. Each frame
-- is a function of elapsed time, so skipped frames never delay a contact.
local Frames = {}
export type Point = { x: number, y: number, h: number, burned: boolean?, restored: boolean? }
-- Piece, center, height, depth, then optional rotation, opacity and width.
export type Draw = (string, number, number, number, number, number?, number?, number?) -> ()
local sin, cos, pi = math.sin, math.cos, math.pi
local function ramp(t: number, start: number, length: number): number
	return math.clamp((t - start) / length, 0, 1)
end
local function ease(t: number): number
	return t * t * (3 - 2 * t)
end

local function ray(
	draw: Draw,
	name: string,
	x: number,
	y: number,
	dx: number,
	dy: number,
	height: number,
	z: number,
	alpha: number
)
	draw(name, x + dx / 2, y + dy / 2, height, z, math.deg(math.atan2(dy, dx)), alpha, math.sqrt(dx * dx + dy * dy))
end

local function spray(draw: Draw, name: string, x: number, y: number, u: number, reach: number, count: number)
	if u <= 0 or u >= 1 then
		return
	end
	for i = 1, count do
		local a = i * 2.4
		local r = reach * (1 - (1 - u) ^ 3) * (0.5 + i % 4 * 0.16)
		draw(name, x + r * cos(a), y + r * sin(a) + 65 * u * u, 26 - 12 * u, 8, math.deg(a) + 95 * u, 1 - u * u)
	end
end

function Frames.riftTime(i: number): number
	return 0.93 + (i - 1) * 0.085
end

function Frames.rift(draw: Draw, t: number, b: Point, targets: { Point }, awake: boolean)
	local x, y = 0, 0
	for _, p in targets do
		x += p.x
		y += p.y
	end
	x /= math.max(#targets, 1)
	y = math.max(330, y / math.max(#targets, 1) - 180)
	local charge = sin(pi * ramp(t, 0, 0.81))
	local wandX, wandY = b.x + b.h * 0.30, b.y - b.h * 0.22
	draw("swirl", wandX, wandY, 50 + 145 * charge, 5, t * 540, charge)
	draw("starSmall", wandX, wandY, 55 + 50 * charge, 6, -t * 210, charge)
	local gate = ease(ramp(t, 0.08, 0.37)) * (1 - ease(ramp(t, 0.89, 0.34)))
	if gate > 0 then
		local w = gate * (if awake then 185 else 158)
		local h = 385 * math.sqrt(gate)
		draw("riftLeft", x - w, y, h, 3, 0, 1)
		draw("riftRight", x + w, y, h, 3, 0, 1)
		draw("ripple", x, y, 180 * gate, 2, 0, 0.85, 2 * w)
		for i = 1, 14 do
			local a = i * 2 * pi / 14 + t * 3.1
			draw("starGreen", x + cos(a) * w, y + sin(a) * h * 0.47, 16 + 12 * sin(i + t * 13), 4, 0, gate)
		end
	end
	for i, p in targets do
		local localTime = t - Frames.riftTime(i)
		local arrive = ease(ramp(localTime, -0.59, 0.37))
		if localTime <= -0.59 or localTime > 0.5 then
			continue
		end
		local slash = ease(ramp(localTime, -0.13, 0.14))
		local xx = x + (p.x - 138 - x) * arrive + slash * 41
		local yy = y + (p.y - 17 - y) * arrive - 65 * sin(pi * arrive)
		local pose = if localTime < -0.37
			then "copyIdle"
			elseif localTime < -0.14 then "copyCast"
			elseif localTime < -0.025 then "copySwing"
			elseif localTime < 0.094 then "copyThrust"
			elseif localTime < 0.23 then "copyFade"
			else "copyFade2"
		local h = math.min(240, p.h * 1.22) * (0.46 + 0.54 * arrive)
		if localTime < -0.18 then
			draw("starGreen", xx - 20, yy, 58, 4, 0, 0.8)
		end
		draw(pose, xx, yy, h, 5, 0, (1 - ramp(localTime, 0.23, 0.27)) * math.min(1, arrive * 4))
		if localTime >= 0 then
			local u = ramp(localTime, 0, 0.39)
			draw(
				"star",
				p.x,
				p.y,
				(if awake then 245 else 214) * (0.28 + 0.72 * sin(pi * u ^ 0.52)),
				7,
				24 * u,
				1 - u * u
			)
			spray(draw, "starSmall", p.x, p.y, u, 156, 6)
			spray(draw, "starGreen", xx, yy, ramp(localTime, 0.1, 0.4), 142, 5)
		end
	end
end

-- Sweep in angular order. A target closer to the muzzle can have a very
-- different angle even when two heroes are on the same row.
local function slope(hand: Point, p: Point): number
	return (p.y - hand.y) / math.max(50, hand.x - p.x)
end
function Frames.beamAngles(hand: Point, targets: { Point }): (number, number)
	local lo, hi = 0, 0.13
	for _, p in targets do
		local s = slope(hand, p)
		lo, hi = math.min(lo, s), math.max(hi, s)
	end
	return lo - 0.056, hi + 0.057
end
function Frames.beamTime(hand: Point, p: Point, lo: number, hi: number): number
	return 1.055 + 0.365 * math.clamp((slope(hand, p) - lo) / (hi - lo), 0, 1)
end

function Frames.beam(
	draw: Draw,
	t: number,
	b: Point,
	hand: Point,
	targets: { Point },
	lo: number,
	hi: number,
	awake: boolean
)
	local x, y = hand.x, hand.y
	local charge = ramp(t, 0, 0.97)
	if t < 1.09 then
		for i = 1, 2 do
			local palm = b.x - b.h * (if i == 1 then 0.42 else 0.185)
			local px = palm + (x - palm) * ease(ramp(t, 0.78, 0.22))
			local py = b.y + b.h * 0.017
			draw("handOrb", px, py, (22 + charge * 76) * (1 + 0.09 * sin(t * 53)), 5, 180, 1)
			for j = 1, 7 do
				local u = (t * 1.9 + j / 7) % 1
				local a = j * 2.4 + 3 * t + i * pi
				local r = (1 - u) ^ 2 * 174
				draw("orb", px + r * cos(a), py + r * sin(a), 8 + u * 12, 4, math.deg(a) + 180, math.min(1, 4 * u))
			end
		end
		draw("brackets", x, y, 293 - 151 * charge, 3, 90 * charge, charge * 0.72)
	end
	if t >= 0.97 and t < 1.58 then
		local u = ramp(t, 1.055, 0.365)
		local angle = lo + (hi - lo) * u
		local length = (x + 150) * ramp(t, 0.97, 0.066)
		local fall = 1 - ramp(t, 1.42, 0.16)
		local width = (if awake then 153 else 119) * fall * (1 + 0.07 * sin(96 * t))
		if t >= 1.055 then
			ray(draw, "beamThick", x, y, -length, angle * length, width, 4, 1)
			ray(draw, "beamThin", x, y, -length, angle * length, width * 0.32, 5, 0.95)
		else
			ray(draw, "beamThin", x, y, -length, angle * length, 34, 4, 1)
		end
		draw("muzzle", x - 56, y, 177 * fall, 5, 180 - math.deg(math.atan(angle)), 1)
		draw("burst", x, y, 151 * fall, 6, t * 427, 1)
	end
	for _, p in targets do
		local dt = t - Frames.beamTime(hand, p, lo, hi)
		if dt >= 0 and dt < 0.47 then
			local u = dt / 0.47
			draw("burstBig", p.x, p.y, 240 * (0.35 + 0.65 * sin(pi * u ^ 0.5)), 7, u * 33, 1 - u * u)
			spray(draw, "shards", p.x, p.y, u, 193, if p.burned then 11 else 4)
			if p.burned then
				draw("brackets", p.x, p.y, 165 + u * 154, 7, -46 * u, 1 - u)
			end
		end
	end
end

-- The ring conceals all three bodies before the formation fans out.
function Frames.split(draw: Draw, t: number, b: Point, group: { Point })
	local open = math.sin(pi * ramp(t, 0, 0.86))
	draw("ripple", b.x, b.y, 350 * open, 3, 0, open)
	draw("rippleStar", b.x, b.y, 217 * open, 5, t * 180, open)
	for _, p in group do
		local u = ease(ramp(t, 0.17, 0.56))
		local x = b.x + (p.x - b.x) * u
		local y = b.y + (p.y - b.y) * u - 105 * sin(pi * u)
		if p.h <= 0 then
			continue
		end
		if not p.restored then
			draw("idle", x, y, p.h * (0.6 + 0.4 * u), 4, 0, ramp(t, 0.17, 0.09))
		end
		draw("question", x, y - p.h * 0.62 - 36 * u, 82 * u, 6, 0, 1 - ramp(t, 0.85, 0.39))
		spray(draw, "starGreen", p.x, p.y, ramp(t, 0.56, 0.52), 180, 5)
	end
end

function Frames.overload(draw: Draw, t: number, b: Point)
	local x, y = b.x, b.y
	local u = ramp(t, 0, 0.6)
	local burst = ramp(t, 0.56, 0.65)
	for i = 1, 3 do
		local a = (t + i * 0.13) * 220
		draw("brackets", x, y, (420 + 86 * i) * (1 - 0.83 * u) + 360 * burst, 2, a, (1 - burst) * 0.76)
	end
	draw("twinOrbs", x, y, 97 + 155 * u, 3, t * 330, 1 - u)
	draw("burstBig", x, y, 60 + 188 * u + 167 * burst, 6, t * 172, 1 - burst)
	for i = -1, 1, 2 do
		local distance = 265 * (1 - (1 - burst) ^ 2)
		draw("vent", x + distance * i, y - 48 * burst, 157, 7, if i == 1 then 180 else 0, sin(pi * burst))
	end
	spray(draw, "shards", x, y, burst, 337, 17)
end
return Frames
