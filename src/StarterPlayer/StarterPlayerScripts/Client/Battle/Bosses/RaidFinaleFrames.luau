--!strict
-- Geometry in the same 1920 x 1080 coordinates as RaidFrames. The charge
-- and detonation have separate clocks. Only the server can end the charge.
local Base = require(script.Parent.RaidFrames)
type Point = Base.Point
type Draw = Base.Draw
local F = {}
local sin, cos, pi = math.sin, math.cos, math.pi
local function unit(x: number): number
	return math.clamp(x, 0, 1)
end
local function ease(x: number): number
	local u = unit(x)
	return u * u * (3 - 2 * u)
end
local function sparks(draw: Draw, key: string, p: Point, u: number, r: number, n: number)
	if u <= 0 or u >= 1 then
		return
	end
	for i = 1, n do
		local a = i * 2.4
		local d = r * (1 - (1 - u) ^ 3) * (0.57 + 0.14 * (i % 4))
		draw(key, p.x + cos(a) * d, p.y + sin(a) * d + 98 * u * u, 38 - 25 * u, 8, 90 * i + u * 230, 1 - u * u)
	end
end

-- Socket angles match the colored segments in the stoneRing texture.
local sockets = { 116, 218, 325, 22, 168, 270 }
function F.charge(draw: Draw, t: number, b: Point, ring: Point, stones: { string })
	local open = ease(t / 0.37)
	local full = ease((t - 0.85) / 0.24)
	local spin = math.max(0, t - 0.97) * 67
	local x, y = ring.x, ring.y
	local height = ring.h * open * (1 + 0.042 * sin(8 * t))
	local handX, handY = b.x - b.h * 0.31, b.y - b.h * 0.2
	draw("flare", handX, handY, 157, 4, -222 * t, 1 - ease((t - 0.7) / 0.36))
	draw("ring", x, y, 0.69 * height, 3, -260 * t, 1 - full)
	draw("stoneRing", x, y, height, 3, spin, full)
	draw("pinwheel", x, y, height * (0.44 + 0.12 * sin(t * 9)), 4, -310 * t, full)
	for i, key in stones do
		local u = ease((t - 0.09 - (i - 1) * 0.098) / 0.42)
		local a = math.rad(sockets[i] + spin)
		local dx = x + 0.45 * height * cos(a)
		local dy = y + 0.45 * height * sin(a)
		local arc = sin(pi * u)
		local px = handX + (dx - handX) * u + arc * 80 * cos(i)
		local py = handY + (dy - handY) * u - arc * (130 + i * 19)
		draw("stone" .. key, px, py, 51 + 24 * arc, 6, 320 * (1 - u) + spin, unit(u * 8))
		draw("spark", px, py, 82, 7, t * 210, arc * 0.9)
	end
	for i = 1, 16 do
		local a = t * 1.6 + i * pi / 8
		local r = height * (0.58 + 0.04 * sin(t * 5 + i))
		draw("spark", x + r * cos(a), y + r * sin(a), 13 + 7 * cos(i + 9 * t), 5, t * 120, open)
	end
end

function F.ruin(draw: Draw, t: number, ring: Point, heroes: { Point })
	local close = ease(t / 0.14)
	draw("stoneRing", ring.x, ring.y, ring.h * (1 - close), 4, t * 780, 1 - close)
	draw("fan", ring.x, ring.y, ring.h * (0.65 + t), 5, -510 * t, 1 - unit(t / 0.42))
	for i, p in heroes do
		local u = unit(t / 0.55)
		local flash = sin(pi * u ^ 0.48)
		draw("nova", p.x, p.y, 98 + 238 * flash, 6, i * 44 + u * 56, 1 - u * u)
		draw("slashRing", p.x, p.y, 123 + 244 * (1 - (1 - u) ^ 3), 5, -220 * u, 1 - u)
		sparks(draw, "spark", p, u, 207, 10)
	end
end

-- Slice the hero's own pose. Each tile leaves at a different time from
-- top right to bottom left. DustBack runs the same paths in reverse.
F.columns = 6
F.rows = 5
function F.tile(t: number, col: number, row: number): (number, number, number, number)
	local u = unit((t - 0.27 - 0.048 * (F.columns - col) - 0.045 * (row - 1)) / 0.53)
	local a = col * 2.4 + row * 0.89
	return (160 + 93 * sin(a)) * u * u, (-195 + 110 * cos(a)) * u, 125 * sin(a) * u, 1 - u * u
end
function F.snap(draw: Draw, t: number, b: Point)
	draw("flare", b.x - b.h * 0.31, b.y - b.h * 0.2, 208, 6, t * 390, sin(pi * unit(t / 0.48)))
end
function F.dust(draw: Draw, s: number, p: Point)
	local u = unit((s - 0.18) / 1.06)
	draw("slashRing", p.x, p.y, p.h * (1.1 + 0.65 * sin(pi * u)), 4, 365 * u, sin(pi * u ^ 0.58))
	for i = 1, 4 do
		local v = unit((s - 0.23 - i * 0.058) / 0.77)
		draw(
			"dust",
			p.x + 155 * v + cos(i * 4) * 60,
			p.y - 130 * v + sin(i * 4) * 68,
			p.h * (0.63 + v),
			6,
			36 * i + 55 * v,
			sin(pi * v)
		)
	end
end

-- Three stations span the front and back rows even with one survivor.
export type Field = { front: number, back: number, floor: number }
function F.field(team: { Point }): Field
	local front, back, y = -math.huge, math.huge, 0
	for _, p in team do
		front, back = math.max(front, p.x), math.min(back, p.x)
		y += p.y + p.h / 2
	end
	if #team == 0 then
		return { front = 740, back = 340, floor = 800 }
	end
	local mid = (front + back) / 2
	local radius = math.max(152, (front - back) / 2)
	return { front = mid + radius, back = mid - radius, floor = y / #team }
end
function F.station(field: Field, p: Point): number
	return math.clamp(math.round(2 * (field.front - p.x) / (field.front - field.back)), 0, 2) + 1
end
local function strike(i: number): number
	return 0.69 + 0.254 * (i - 1)
end
function F.contact(field: Field, p: Point): number
	return strike(F.station(field, p))
end
local pillars = { "pillarA", "pillarB", "pillarC" }
function F.dominion(draw: Draw, t: number, b: Point, team: { Point }, field: Field, hot: boolean)
	local x, y = (field.front + field.back) / 2, field.floor
	local w = field.front - field.back + 368
	local grow = ease(t / 0.42) * (1 - ease((t - 1.42) / 0.44))
	local lit = ease((t - 0.27) / 0.3)
	local hold = 1 - ease((t - 1.2) / 0.26)
	draw("circleFlat", x, y, 236 * grow, 1, 0, 1 - 0.6 * lit, w * grow)
	draw("circleRising", x, y - 84, 393 * grow, 2, 0, lit * 0.83, w * grow)
	draw("runeCircle", b.x, b.y, 415 * ease(t / 0.33), 2, 160 * t, hold * 0.68)
	for _, side in { -1, 1 } do
		draw("burst", b.x + side * b.h * 0.45, b.y - 46, 100 + 21 * sin(t * 47), 5, side * 320 * t, hold)
	end
	for i, key in pillars do
		local px = field.front - (i - 1) * (field.front - field.back) / 2
		local dt = t - strike(i)
		if dt >= -0.24 and dt < 0.49 then
			local u = unit(dt / 0.49)
			local on = ease((dt + 0.09) / 0.09) * (1 - u * u)
			draw("runeSmall", px, y, 105, 4, 0, ease((dt + 0.24) / 0.16) * (1 - u), 237)
			local h = (if hot then 741 else 643) * (1 + 0.058 * sin(t * 51 + i))
			draw(key, px, y - h / 2, h, 5, 0, on, (if hot then 341 else 268) * (0.75 + 0.25 * cos(t * 51)))
			draw("arc", px - 89, y - 188, 140, 6, -25, on)
			draw("arc", px + 98, y - 310, 154, 6, 158, on)
		end
	end
	for _, p in team do
		local dt = t - F.contact(field, p)
		if dt >= 0 and dt < 0.53 then
			local u = dt / 0.53
			draw("starburst", p.x, p.y, 86 + 198 * sin(pi * u ^ 0.54), 7, 87 * u, 1 - u * u)
			draw("sigilBurst", p.x, p.y, 93 + 192 * u, 6, -150 * u, 1 - u)
			sparks(draw, "spark", p, u, 153, 7)
		end
	end
end
function F.unleashed(draw: Draw, t: number, b: Point)
	local y = b.y + b.h / 2
	local u = ease(t / 0.57)
	local burst = unit((t - 0.41) / 0.67)
	for i = 1, 3 do
		draw("runeCircle", b.x, b.y, (590 - i * 65) * (1 - u) + 370 * burst, 3, i * 64 + 260 * t, 1 - burst)
	end
	draw("runeBurst", b.x, b.y - 76, 530 * u, 4, 0, 1 - burst)
	for _, side in { -1, 1 } do
		draw("pillarB", b.x + side * (143 + 93 * burst), y - 325, 650, 5, side * 7, sin(pi * burst))
	end
	sparks(draw, "spark", b, burst, 337, 18)
end
return F
