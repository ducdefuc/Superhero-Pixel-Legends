--!strict
-- Photon Wraith's Nowhere to Duck: the lights go out. Three beams cross the screen at knee height and the
-- enemies they miss jump over them; three more come at head height and the others duck ("RowSweep" and
-- "RowMiss"). Then a grid from the floor to the sky lights up and rolls over the whole line (the battle's blast).

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)
local SkinLooks = require(script.Parent.SkinLooks)

local NowhereToDuck = { noHits = true, onScreen = true, impactLater = true }

local DARK = Color3.fromRGB(16, 2, 20)
local GLARE = Color3.fromRGB(255, 190, 250)
local HAND = Vector2.new(0.62, 0.68)
-- How high the two walls are, in heights of an enemy.
local KNEE, HEAD = 0.2, 0.86
-- UltimateCatalog's FINALES has them too: how long a wall, and the grid, take to the middle of the line.
local SWEEP, ROLL = 0.1, 0.2
-- From the second wall to the grid lighting up.
local RELIEF = 0.42
local TOP, BOTTOM = 0.03, 0.92
local LONGEST = 5

type Night = {
	ground: Frame,
	shade: Frame,
	grid: Frame?,
	-- Whom the last wall missed.
	missed: { [Frame]: boolean },
}

local nights: SceneKeeper.Keeper<Night> = SceneKeeper.new()

local function start(layer: Frame, ground: Frame, source: number, dark: Color3): Night
	NowhereToDuck.clear(layer, source)
	local g = FX.holder(ground, "NowhereToDuck", LONGEST)
	local night: Night = { ground = g, shade = FX.shade(g, dark), grid = nil, missed = {} }
	nights.keep(layer, source, night)
	FX.tween(night.shade, 0.12, { BackgroundTransparency = 0.24 })
	return night
end

function NowhereToDuck.play(scene: FX.Scene)
	local p = scene.pieces
	scene.holdPose(2.8)
	local h = FX.holder(scene.effectLayer, "NowhereToDuckStart", 1.4)
	local hand = scene.onHero(SkinLooks.point(scene, "hands", HAND))
	if not scene.waveOver then
		start(scene.effectLayer, scene.groundLayer, scene.source or 0, SkinLooks.wash(scene, DARK))
	end
	FX.pop(h, "Out", p.bits, scene.hero.center, 0, { from = 0.5, to = 2.6, time = 0.4, zIndex = 5 })
	-- In the dark there's only his hand, and a sight that looks at each of them.
	local sight = p.sight
	if sight then
		local art = FX.image("Sight", sight, 7, h)
		art.Position = hand
		FX.grow(art, 0.2, 0.8, 0.16, Enum.EasingStyle.Back)
		for i, spot in scene.screenEnemies or {} do
			if i <= 5 then
				FX.tweenLater(0.12 + 0.1 * i, art, 0.08, { Position = spot.center })
			end
		end
		FX.fade(art, 0.12, 0.66)
	end
	FX.pop(h, "Charge", p.star, hand, 0.3, { from = 0.1, to = 1, time = 0.5, zIndex = 6 })
end

-- Where the line's upper and lower row stand, and how tall one of them is.
local function rows(line: { FX.Spot }, hero: FX.Spot): (number, number, number)
	local top, bottom, tall = math.huge, -math.huge, hero.height
	for _, spot in line do
		top = math.min(top, spot.feet.Y.Scale)
		bottom = math.max(bottom, spot.feet.Y.Scale)
		if not spot.boss then
			tall = spot.height
		end
	end
	if #line == 0 then
		top, bottom = hero.feet.Y.Scale - 0.06, hero.feet.Y.Scale + 0.05
	elseif bottom - top < 0.05 then
		top -= 0.05
		bottom += 0.05
	end
	return top, bottom, tall
end

local function sweep(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local stage = context.count or 1
	local source = context.source
	local night = nights.get(layer, source)
	if night == nil or night.ground.Parent == nil then
		night = start(layer, ground, source, SkinLooks.wash(context, DARK))
	end
	local current = night :: Night
	table.clear(current.missed)
	local line = context.line()
	local top, bottom, tall = rows(line, context.hero)
	local h = FX.holder(layer, "RowSweep", 1.2)
	local x = FX.on(context.hero, SkinLooks.point(context, "hands", HAND)).X.Scale
	local up = tall * (if stage == 1 then KNEE else HEAD)
	FX.pop(h, "Muzzle", p.fan, UDim2.fromScale(x + 0.03, (top + bottom) / 2 - up), 0, {
		from = 0.3,
		to = 0.9,
		time = 0.26,
		zIndex = 6,
	})
	local ray = p.ray
	if ray then
		for i = 0, 2 do
			local y = top + (bottom - top) * i / 2 - up
			local art = FX.beam(
				h,
				"Beam",
				ray,
				UDim2.fromScale(x, y),
				UDim2.fromScale(1.04, y),
				0.62 + 0.08 * i,
				4 + i,
				SWEEP * 1.7
			)
			FX.tweenLater(SWEEP * 1.7 + 0.14, art, 0.14, { Size = UDim2.fromScale(1.04 - x, 0) })
			FX.tweenLater(SWEEP * 1.7 + 0.16, art, 0.12, { ImageTransparency = 1 })
		end
	end
	FX.after(h, SWEEP, function()
		for i, spot in line do
			if spot.root and current.missed[spot.root] then
				continue
			end
			local at = FX.on(spot, Vector2.new(0, if stage == 1 then 0.25 else 0.75))
			FX.pop(h, "Hit", p.star, at, 0, { from = 0.3, to = 1.15, time = 0.34, zIndex = 8, rotation = 25 * i })
			FX.carry(h, spot, 0.3, function(t)
				return UDim2.fromScale(0.02 * math.sin(t * math.pi), 0), 12 * math.sin(t * math.pi)
			end)
		end
	end)
	if stage == 2 then
		-- Everyone's still there. Then the grid.
		FX.after(current.ground, RELIEF, function()
			if nights.get(layer, source) == current then
				NowhereToDuck.build(layer, current, p, line, context.hero, 0.3)
			end
		end)
	end
end

local function missed(layer: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local night = nights.get(layer, context.source)
	if night and spot.root then
		night.missed[spot.root] = true
	end
	local h = FX.holder(layer, "RowMiss", 0.8)
	local jump = (context.count or 1) == 1
	FX.carry(h, spot, 0.46, function(t)
		local s = math.sin(math.min(1, t * 1.05) * math.pi)
		if jump then
			return UDim2.fromScale(0, -0.11 * s), -8 * s
		end
		-- Bent over backwards, under it.
		return UDim2.fromScale(0.018 * s, 0.035 * s), 46 * s
	end)
end

-- The grid, just in front of the line: upright beams from the floor to the sky, level ones through them, and
-- a star where they cross. `seconds`: how long until all of it is lit.
function NowhereToDuck.build(
	layer: Frame,
	night: Night?,
	p: { [string]: FX.Piece },
	line: { FX.Spot },
	hero: FX.Spot,
	seconds: number
): Frame
	local left = FX.span(line, hero)
	local grid = FX.holder(layer, "Grid", 3)
	grid.ZIndex = 5
	if night then
		night.grid = grid
	end
	local ray = p.ray
	if ray == nil then
		return grid
	end
	local first, gap = left - 0.13, 0.052
	for i = 0, 2 do
		local x = first + gap * i
		FX.after(grid, seconds * 0.3 * i / 2, function()
			FX.beam(grid, "Upright", ray, UDim2.fromScale(x, BOTTOM), UDim2.fromScale(x, TOP), 0.42, 3, seconds * 0.5)
		end)
	end
	for i = 0, 5 do
		local y = BOTTOM - 0.06 - (BOTTOM - TOP - 0.1) * i / 5
		FX.after(grid, seconds * (0.25 + 0.1 * i), function()
			FX.beam(
				grid,
				"Level",
				ray,
				UDim2.fromScale(first - 0.02, y),
				UDim2.fromScale(first + gap * 2 + 0.02, y),
				0.36,
				3,
				seconds * 0.2
			)
			for n = 0, 2 do
				local star = p.spark
				if star then
					local art = FX.image("Star", star, 4, grid)
					art.Position = UDim2.fromScale(first + gap * n, y)
					FX.grow(art, 0.2, if (n + i) % 2 == 0 then 0.95 else 0.7, 0.12, Enum.EasingStyle.Back)
				end
			end
		end)
	end
	return grid
end

local function blast(layer: Frame, ground: Frame, context: FX.Later)
	local p, spots = context.pieces, context.spots
	local dark = nights.take(layer, context.source)
	local g = FX.holder(ground, "NowhereToDuckFloor", 2)
	local grid: Frame? = nil
	for _, night in dark do
		grid = night.grid or grid
		FX.after(g, ROLL, function()
			night.ground:Destroy()
		end)
	end
	if #spots == 0 then
		if grid then
			grid:Destroy()
		end
		return
	end
	local h = FX.holder(layer, "NowhereToDuckGrid", 2)
	local left, right, floor = FX.span(spots, context.hero)
	-- (It waited for this wave: it lights up at once.)
	local rolling = if grid and grid.Parent then grid else NowhereToDuck.build(layer, nil, p, spots, context.hero, 0.05)
	local far = UDim2.fromScale(right - left + 0.3, 0)
	FX.tween(rolling, ROLL * 2.2, { Position = far }, Enum.EasingStyle.Linear)
	FX.after(rolling, ROLL * 2.2, function()
		rolling:Destroy()
	end)
	local middle = UDim2.fromScale((left + right) / 2, floor - 0.12)
	FX.after(h, ROLL, function()
		context.impact(middle)
		local glare = FX.shade(g, SkinLooks.glare(context, GLARE))
		glare.BackgroundTransparency = 0.25
		FX.tween(glare, 0.5, { BackgroundTransparency = 1 })
	end)
	FX.pop(h, "Nova", p.nova, middle, ROLL, { from = 0.3, to = 1.75, time = 0.7, zIndex = 7 })
	for i, spot in spots do
		local share = (spot.center.X.Scale - left) / math.max(right - left, 0.01)
		local t = ROLL * (0.7 + 0.7 * share)
		FX.pop(h, "Cross", p.cross, spot.center, t, {
			from = 0.3,
			to = if spot.boss then 1.7 else 1.15,
			time = 0.55,
			zIndex = 9,
			rotation = 15 * i,
		})
		FX.pop(h, "Bits", p.bits, FX.on(spot, Vector2.new(0, 0.8)), t + 0.1, {
			from = 0.5,
			to = 1.5,
			time = 0.45,
			zIndex = 8,
		})
		FX.after(h, t, function()
			FX.carry(h, spot, 0.36, function(s)
				return UDim2.fromScale(0.045 * math.sin(s * math.pi), -0.03 * math.sin(s * math.pi)),
					18 * math.sin(s * math.pi)
			end)
		end)
	end
end

function NowhereToDuck.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "RowSweep" then
		sweep(layer, ground, context)
	elseif context.stage == "RowMiss" then
		missed(layer, context)
	else
		blast(layer, ground, context)
	end
end

-- The wave is over: the lights come back on (the grid still comes, in the next wave).
function NowhereToDuck.release(layer: Frame, source: number?)
	for _, night in nights.take(layer, source) do
		if night.grid then
			night.grid:Destroy()
		end
		if night.ground.Parent then
			FX.tween(night.shade, 0.3, { BackgroundTransparency = 1 })
			FX.after(night.ground, 0.35, function()
				night.ground:Destroy()
			end)
		end
	end
end

function NowhereToDuck.clear(layer: Frame, source: number?)
	for _, night in nights.take(layer, source) do
		if night.grid then
			night.grid:Destroy()
		end
		night.ground:Destroy()
	end
end

return NowhereToDuck
