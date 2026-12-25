--!strict
-- Ultrasonic Maestro's The Drop: a ring of light beats on the floor under the line, sooner and sooner,
-- and the enemies jump with it (the battle's "Beat"). On the last one everything stops: they hang in
-- the air and the light goes down. Then it drops (the battle's blast).

local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)

local TheDrop = { noHits = true, onScreen = true, impactLater = true }

local DARK = Color3.fromRGB(18, 2, 26)
local CANNON = Vector2.new(0.42, 0.86)
-- BattleSim's song (HeroDefinitions' beats): how many, and the silence after the last.
local COUNT, HOLD = 8, 0.6
-- UltimateCatalog's FINALES has it too.
local DROP = 0.1
-- It's over by then even if the battle never says so.
local LONGEST = 6

type Song = { holder: Frame, ground: Frame, shade: Frame, floor: ImageLabel?, scale: UIScale?, size: number }

local songs: SceneKeeper.Keeper<Song> = SceneKeeper.new()

local function start(
	layer: Frame,
	ground: Frame,
	source: number,
	p: { [string]: FX.Piece },
	line: { FX.Spot },
	hero: FX.Spot
): Song
	TheDrop.clear(layer, source)
	local g = FX.holder(ground, "TheDropFloor", LONGEST)
	local left, right, feet = FX.span(line, hero)
	local size = 1
	local piece = p.floor
	local floor, scale = nil :: ImageLabel?, nil :: UIScale?
	if piece then
		-- As wide as the line is.
		size = math.clamp((right - left + 0.14) / piece.size.X.Scale, 1.6, 3)
		local art = FX.image("Floor", piece, 2, g)
		art.Position = UDim2.fromScale((left + right) / 2, feet)
		art.ImageTransparency = 1
		FX.tween(art, 0.3, { ImageTransparency = 0.45 })
		floor, scale = art, FX.grow(art, size * 0.4, size, 0.3)
	end
	local song = {
		holder = FX.holder(layer, "TheDrop", LONGEST),
		ground = g,
		shade = FX.shade(g, DARK),
		floor = floor,
		scale = scale,
		size = size,
	}
	FX.tween(song.shade, 0.3, { BackgroundTransparency = 0.7 })
	songs.keep(layer, source, song)
	return song
end

function TheDrop.play(scene: FX.Scene)
	local p = scene.pieces
	scene.holdPose(1.3)
	local h = FX.holder(scene.effectLayer, "TheDropStart", 1)
	local cannon = scene.onHero(Vector2.new(0.5, 0.92))
	FX.pop(h, "Switch", p.star, cannon, 0.02, { from = 0.2, to = 1.3, time = 0.3, zIndex = 6 })
	FX.pop(h, "On", p.small, cannon, 0.08, { from = 0.4, to = 1.5, time = 0.4, zIndex = 5 })
	if not scene.waveOver then
		start(scene.effectLayer, scene.groundLayer, scene.source or 0, p, scene.screenEnemies or {}, scene.hero)
	end
end

local function beat(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	local count = context.count or 1
	local line = context.line()
	local song = songs.get(layer, context.source)
	if song == nil or song.holder.Parent == nil then
		song = start(layer, ground, context.source, p, line, context.hero)
	end
	local h = FX.holder(layer, "Beat", 1)
	local g = FX.holder(ground, "BeatFloor", 1)
	-- Out of the cannon, a size bigger every two beats.
	local waves = { p.chirp, p.w2, p.w3, p.big4 or p.big3 }
	local wave = waves[math.min(math.ceil(count / 2), #waves)]
	local from = FX.on(context.hero, CANNON)
	FX.throw(h, "Wave", wave, from, from + UDim2.fromScale(0.1, -0.13), 0.24, 0, function() end)
	FX.tween(song.shade, 0.12, { BackgroundTransparency = 0.7 - 0.03 * count })
	local scale, floor = song.scale, song.floor
	if scale and floor then
		scale.Scale = song.size * 1.14
		FX.tween(scale, 0.18, { Scale = song.size })
		floor.ImageTransparency = 0
		FX.tween(floor, 0.25, { ImageTransparency = 0.5 })
	end
	local last = count >= COUNT
	local jump = 0.03 + 0.005 * count
	-- The next beat comes sooner every time: they're down again before it does.
	local up = math.max(0.11, 0.27 - 0.022 * count)
	for i, spot in line do
		FX.pop(g, "Step", p.floor, spot.feet, 0, { from = 0.3, to = 0.8 + 0.03 * count, time = 0.28 })
		FX.pop(h, "Note", if i % 2 == count % 2 then p.small else p.chirp, FX.on(spot, Vector2.new(0, 0.5)), 0.02, {
			from = 0.3,
			to = 0.7,
			time = 0.2,
			zIndex = 5,
		})
		if last then
			-- Up, and then nothing: they hang there until it drops.
			FX.carry(h, spot, HOLD + DROP, function(t)
				local y = if t < 0.22
					then math.sin(t / 0.22 * math.pi / 2)
					elseif t > 0.86 then 1 - ((t - 0.86) / 0.14) ^ 2
					else 1
				return UDim2.fromScale(0, -0.085 * y), 7 * y * (if i % 2 == 0 then 1 else -1)
			end)
		else
			FX.carry(h, spot, up, function(t)
				return UDim2.fromScale(0, -jump * math.sin(t * math.pi)), 0
			end)
		end
	end
	if last then
		FX.tween(song.shade, 0.2, { BackgroundTransparency = 0.22 }, nil, nil, 0.13)
		if floor then
			FX.tweenLater(0.26, floor, 0.12, { ImageTransparency = 0.85 })
		end
	end
end

local function drop(layer: Frame, ground: Frame, context: FX.Later)
	local p = context.pieces
	for _, song in songs.take(layer, context.source) do
		song.holder:Destroy()
		if song.floor then
			song.floor:Destroy()
		end
		FX.tweenLater(DROP, song.shade, 0.5, { BackgroundTransparency = 1 })
		FX.after(song.ground, DROP + 0.6, function()
			song.ground:Destroy()
		end)
	end
	local spots = context.spots
	if #spots == 0 then
		return
	end
	local h = FX.holder(layer, "Drop", 2)
	local g = FX.holder(ground, "DropFloor", 2)
	local left, right, feet = FX.span(spots, context.hero)
	local middle = UDim2.fromScale((left + right) / 2, feet - 0.11)
	local flower = p.flower or p.disc
	if flower then
		local art = FX.image("Flower", flower, 8, h)
		art.Position = middle - UDim2.fromScale(0, 0.55)
		local scale = FX.grow(art, 0.8, 1.1, DROP)
		FX.tween(art, DROP, { Position = middle }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		FX.after(h, DROP, function()
			scale.Scale = 1.75
			FX.tween(scale, 0.35, { Scale = 1.45 }, Enum.EasingStyle.Back)
			FX.tween(art, 0.7, { Rotation = 45 })
			FX.fade(art, 0.35, 0.35)
		end)
	end
	FX.after(h, DROP, function()
		context.impact(middle)
	end)
	for i = 0, 2 do
		FX.pop(g, "Floor", p.floor, UDim2.fromScale(middle.X.Scale, feet), DROP + 0.1 * i, {
			from = 0.8,
			to = 3.4 - 0.5 * i,
			time = 0.55,
		})
	end
	FX.pop(h, "Ring", p.ring, middle, DROP, { from = 0.4, to = 2.2, time = 0.45, zIndex = 6 })
	FX.pop(h, "Cross", p.cross, middle, DROP + 0.12, { from = 0.6, to = 2.1, time = 0.45, zIndex = 7 })
	for i, spot in spots do
		FX.pop(h, "Star", p.star, spot.center, DROP + 0.02 * i, {
			from = 0.4,
			to = 1.4,
			time = 0.4,
			zIndex = 9,
			rotation = 24 * i,
		})
		FX.pop(h, "Bits", p.bits, spot.center, DROP + 0.12 + 0.02 * i, {
			from = 0.6,
			to = 1.7,
			time = 0.5,
			zIndex = 9,
			rotation = 40 * i,
		})
	end
end

function TheDrop.update(layer: Frame, ground: Frame, context: FX.Later)
	if context.stage == "Beat" then
		beat(layer, ground, context)
	else
		drop(layer, ground, context)
	end
end

-- The wave is over, or he fell: the lights come back on.
function TheDrop.release(layer: Frame, source: number?)
	for _, song in songs.take(layer, source) do
		song.holder:Destroy()
		if song.ground.Parent then
			FX.tween(song.shade, 0.3, { BackgroundTransparency = 1 })
			if song.floor then
				FX.fade(song.floor, 0.25, 0)
			end
			FX.after(song.ground, 0.35, function()
				song.ground:Destroy()
			end)
		end
	end
end

function TheDrop.clear(layer: Frame, source: number?)
	for _, song in songs.take(layer, source) do
		song.holder:Destroy()
		song.ground:Destroy()
	end
end

return TheDrop
