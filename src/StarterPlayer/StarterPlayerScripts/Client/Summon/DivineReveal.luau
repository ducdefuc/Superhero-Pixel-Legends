--!strict
-- Reality Fracture. Draw in a centered 640 x 360 space, with overscan for wide screens.
-- The caller owns the beat, render connection, exclusive audio and skip/continue controls.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local Sheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)

local DivineReveal = {}
local V = Vector2.new
local rgb = Color3.fromRGB
local BLACK = rgb(0, 0, 0)
local WHITE = rgb(255, 255, 255)
local ICE = rgb(105, 225, 255)
local BLUE = rgb(33, 90, 255)
local GOLD = rgb(255, 176, 32)
local LEMON = rgb(255, 240, 153)
local GLOW = "rbxasset://textures/particles/sparkles_main.dds"
local FOG = "rbxasset://textures/particles/smoke_main.dds"
local space = Sheets.enemies.Infinity.ultimateEffects
local planet = Sheets.enemies.Galaxus.ultimateEffects
local shard = Sheets.heroes.EbonyMao.ultimateEffects.shard.image
local goldenSpark = Sheets.heroes.GauntletTitan.ultimateEffects.spark.image
local comet = Sheets.heroes.MetalSurfer.ultimateEffects.comet.image
local galaxies = {
	space.galaxy.image,
	Icons.CelestialGalaxies.Gameon,
	planet.earth.image,
	Icons.CelestialGalaxies.Teflan,
	space.galaxyFlat.image,
	Icons.CelestialGalaxies.Scataan,
}

-- Request the flight textures before the reveal can start, independently of
-- BattleView's much larger art queue. Private images need ImageLabel instances.
task.spawn(function()
	local assets = {
		goldenSpark,
		comet,
		shard,
		space.starBurst.image,
		space.star.image,
		Icons.SummonGalaxy,
		Icons.DivineStar,
		Icons.ShockwaveRing,
	}
	table.move(galaxies, 1, #galaxies, #assets + 1, assets)
	local labels = {}
	for _, asset in assets do
		local label = Instance.new("ImageLabel")
		label.Image = asset
		table.insert(labels, label)
	end
	ContentProvider:PreloadAsync(labels)
	for _, label in labels do
		label:Destroy()
	end
end)

-- Eye centers in source card pixels, from left to right on the screen.
local eyes: { [string]: { Vector2 } } = {
	GauntletTitan = { V(91, 37), V(106, 38) },
	DrDemice = { V(102, 34), V(116, 34) },
	Athena = { V(72, 39), V(85, 39) },
	AzureMarvel = { V(97, 29), V(113, 29) },
	InfinityMadRobot = { V(99, 43), V(118, 44) },
	Onslay = { V(103, 52), V(114, 54) },
	Sentri = { V(104, 76), V(118, 76) },
	SymbioteFather = { V(101, 37), V(112, 38) },
}

local function ramp(t: number, a: number, b: number)
	return math.clamp((t - a) / (b - a), 0, 1)
end

local function smooth(t: number, a: number, b: number)
	local p = ramp(t, a, b)
	return p * p * (3 - 2 * p)
end

local function dir(angle: number)
	return V(math.cos(angle), math.sin(angle))
end

local function pos(p: Vector2)
	return UDim2.fromScale(0.5 + p.X / 640, 0.5 + p.Y / 360)
end

local function size(w: number, h: number)
	return UDim2.fromScale(w / 640, h / 360)
end

local function layer(parent: Instance, name: string, z: number, color: Color3?)
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = V(0.5, 0.5)
	f.Position = pos(Vector2.zero)
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color or BLACK
	f.BackgroundTransparency = if color then 0 else 1
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	return f
end

local function image(parent: Instance, asset: string, z: number, tint: Color3?)
	local img = Instance.new("ImageLabel")
	img.Name = "Light"
	img.BackgroundTransparency = 1
	img.Image = asset
	img.ImageColor3 = tint or WHITE
	img.AnchorPoint = V(0.5, 0.5)
	img.Position = pos(Vector2.zero)
	img.Size = size(1, 1)
	if asset ~= GLOW and asset ~= FOG then
		img.ResampleMode = Enum.ResamplerMode.Pixelated
	end
	img.ZIndex = z
	img.Parent = parent
	return img
end

-- Trace a fissure on a fixed grid. Each run of adjacent pixels uses one
-- rectangle, so long horizontal and vertical steps are cheap. The copper
-- underpainting also joins the corners when the camera is between pixels.
local function fissure(parent: Frame, a: Vector2, b: Vector2, width: number)
	local cell = 3.5
	local delta = b - a
	local steps = math.max(1, math.ceil(math.max(math.abs(delta.X), math.abs(delta.Y)) / cell))
	local group = layer(parent, "Fissure", if width > 1.3 then 3 else 2)
	group.Visible = false
	local firstX, firstY = math.round(a.X / cell), math.round(a.Y / cell)
	local x, y = firstX, firstY
	local function emit()
		local location = pos(V(firstX + x, firstY + y) * (cell / 2))
		local w = (math.abs(firstX - x) + 1) * cell
		local h = (math.abs(firstY - y) + 1) * cell
		local hot = layer(group, "Gold", 2, if width > 1.3 then LEMON else GOLD)
		hot.Position = location
		hot.Size = size(w + 0.3, h + 0.3)
		if width > 1.3 then
			local rim = layer(group, "Copper", 1, rgb(154, 57, 8))
			rim.Position = location
			rim.Size = size(w + cell * 1.6, h + cell * 1.6)
		end
	end
	for j = 1, steps do
		local p = (a + delta * (j / steps)) / cell
		local px, py = math.round(p.X), math.round(p.Y)
		if not ((firstX == x and x == px) or (firstY == y and y == py)) then
			emit()
			firstX, firstY = px, py
		end
		x, y = px, py
	end
	emit()
	return group
end

-- Rays split at irregular intervals, joined by short faults across the glass.
-- Reveal each branch from its junction so disconnected cracks never blink in.
local function fracture(root: Frame, rng: Random)
	local glass = layer(root, "Fracture", 4)
	local dark = layer(glass, "Void", 0, BLACK)
	dark.Size = UDim2.fromScale(4, 4)
	local pool = image(glass, FOG, 1, rgb(236, 94, 5))
	local glow = image(glass, GLOW, 5, GOLD)
	local flare = image(glass, goldenSpark, 6)
	local seed = layer(glass, "Heartbeat", 7, WHITE)
	local splinter = image(glass, Icons.Pets.CrackBurst, 6, LEMON)
	local embers = {}
	for i = 1, 38 do
		local ember = layer(glass, "Ember", 4, if i % 3 == 0 then LEMON else GOLD)
		embers[i] = ember
	end
	local cracks = {}
	local function add(a: Vector2, b: Vector2, at: number, w: number)
		-- Cull only segments wholly outside the overscan area.
		if math.min(math.abs(a.X), math.abs(b.X)) > 540 or math.min(math.abs(a.Y), math.abs(b.Y)) > 370 then
			return
		end
		table.insert(cracks, { branch = fissure(glass, a, b, w), at = at })
	end
	local previous = {}
	for i = 1, 13 do
		local angle = i * math.pi * 2 / 13 + rng:NextNumber(-0.15, 0.15)
		local ray = dir(angle)
		local side = V(-ray.Y, ray.X)
		local a = Vector2.zero
		local start = 1.86 + (i % 3) * 0.23 + rng:NextNumber(0, 0.13)
		for j = 1, 10 do
			local distance = (j ^ 1.72) * 12
			local b = ray * distance + side * rng:NextNumber(-1, 1) * (4 + distance * 0.13)
			local at = start + j * 0.051
			add(a, b, at, math.max(0.9, 3.8 - 0.32 * j))
			if j >= 2 and j <= 6 then
				local c = b + dir(angle + rng:NextNumber(0.47, 1.26)) * distance * 0.23
				add(b, c, at + 0.07, 1.2)
				add(c, c + ray * rng:NextNumber(6, 35), at + 0.12, 0.85)
				if previous[j] and rng:NextNumber() < 0.5 then
					add(b, previous[j], math.max(at, 2.52) + 0.13, 0.8)
				end
				previous[j] = b
			end
			a = b
		end
	end
	table.sort(cracks, function(a, b)
		return a.at < b.at
	end)
	local revealed = 0
	return function(t: number)
		glass.Visible = t < 3.52
		if not glass.Visible then
			return
		end
		local pulse = 0
		for _, beat in { 0.25, 0.49, 1.1, 1.34, 1.93, 2.24, 2.57, 3.06 } do
			if t >= beat then
				pulse += math.exp(-(t - beat) * 10)
			end
		end
		local charge = smooth(t, 1.8, 3.05)
		local punch = ramp(t, 3.04, 3.52)
		local recoil = smooth(t, 2.67, 3.02)
		local kick = charge * (1.3 + 6 * pulse) + punch * 6
		local shift = V(-61, 23) * smooth(t, 1.92, 2.22) + V(132, -49) * smooth(t, 2.24, 2.6)
		glass.Position = pos(shift * (1 - recoil) + V(math.sin(77 * t), math.cos(58 * t)) * kick)
		local zoom = 1 + 0.17 * pulse + 0.54 * charge - 0.62 * recoil + 3.1 * punch ^ 2
		glass.Size = UDim2.fromScale(zoom, zoom)
		dark.BackgroundTransparency = smooth(t, 3.03, 3.4)
		local side = 3 + math.round(3 * pulse)
		seed.Size = size(side, side)
		local radius = 22 + 80 * pulse + 105 * charge
		glow.Size = size(radius, radius)
		local star = 6 + 56 * pulse + 48 * charge
		flare.Size = size(star, star)
		pool.Size = size(radius * 2.7, radius * 1.8)
		pool.ImageTransparency = 1 - (0.22 + 0.74 * charge)
		local crackSize = charge * (52 + 55 * pulse) + 440 * punch ^ 2
		splinter.Size = size(crackSize, crackSize)
		for i, ember in embers do
			local age = (t * 1.24 + i * 0.61) % 1
			local distance = (20 + (i % 7) * 12) * (1 - (1 - age) ^ 2)
			local pixel = math.round((1 - age) * charge * 4)
			ember.Position = pos(dir(i * 2.4) * distance)
			ember.Size = size(pixel, pixel)
		end
		while revealed < #cracks and cracks[revealed + 1].at <= t do
			revealed += 1
			local c = cracks[revealed]
			c.branch.Visible = true
		end
	end
end

-- Tumbling splinters of the dark screen, lit on the leading edge. A few
-- fragments stay in orbit behind the title once the camera settles.
local function fragments(root: Frame, rng: Random)
	local holder = layer(root, "BrokenGlass", 5)
	local pieces = {}
	for i = 1, 184 do
		local gold = i % 3 ~= 0
		local color = if gold then GOLD else ICE
		local edge = image(holder, shard, 1, color)
		local face = image(holder, shard, 2, if gold then rgb(61, 32, 28) else rgb(21, 27, 73))
		-- Reuse the two layers for glints while the shard texture loads.
		edge.BorderSizePixel = 0
		edge.BackgroundColor3 = color
		face.BorderSizePixel = 0
		face.BackgroundColor3 = if gold then LEMON else WHITE
		local angle = 2 * math.pi * i / 184 + rng:NextNumber(-0.04, 0.04)
		table.insert(pieces, {
			face = face,
			edge = edge,
			angle = angle,
			start = rng:NextNumber(0.01, 0.24),
			speed = rng:NextNumber(0.76, 1.8),
			length = if i % 9 == 0 then rng:NextNumber(58, 125) else rng:NextNumber(4, 40),
			spin = rng:NextNumber(-360, 360),
		})
	end
	return function(t: number)
		local final = t >= 6.92
		holder.Visible = final or (t >= 3.06 and t <= 4.74)
		if not holder.Visible then
			return
		end
		local loaded = pieces[1].face.IsLoaded
		for i, p in pieces do
			local age = t - (if final then 6.92 else 3.06) - p.start
			local drift = final and i % 4 == 0
			local travel = math.max(0, age) * p.speed
			local r = if drift
				then (128 + i % 17 * 12) * (1 - (1 - ramp(age, 0, 0.83)) ^ 3)
				else 22 + 780 * travel ^ 1.45
			local visible = age >= 0 and r < 770
			p.face.Visible = visible
			p.edge.Visible = visible
			if visible then
				p.edge.BackgroundTransparency = if loaded then 1 else 0
				p.face.BackgroundTransparency = p.edge.BackgroundTransparency
				local angle = p.angle + (if drift then age * 0.09 else travel * 0.25)
				local point = dir(angle) * r
				if drift then
					point = V(point.X * 1.4, point.Y * 0.8)
				end
				if not loaded then
					local px = math.clamp(math.round(p.length / 16), 1, 4)
					p.face.Position = pos(point)
					p.edge.Position = p.face.Position
					p.face.Size = size(px, 4 * px)
					p.edge.Size = size(4 * px, px)
					continue
				end
				local length = p.length * (if drift then 0.32 else 0.5 + travel)
				local height = length * (0.12 + 0.45 * math.abs(math.cos(p.spin * 0.018 * age)))
				local turn = math.deg(angle) + age * p.spin * (if drift then 0.12 else 1)
				p.face.Position = pos(point)
				p.edge.Position = pos(point + dir(angle + 1.57) * math.max(1, height * 0.14))
				p.face.Rotation = turn
				p.edge.Rotation = turn
				p.face.Size = size(length, height)
				p.edge.Size = size(length * 1.04, height * 1.06)
			end
		end
	end
end

-- Bank across the breach, dive around the foreground planets and brake at
-- the hero. All depth layers share a vanishing point, including the portrait.
local function flight(t: number)
	local u = ramp(t, 3.04, 5.97)
	local brake = smooth(t, 5.34, 5.97)
	local aim = V(167 * math.sin(9.2 * u), 82 * math.sin(15 * u - 0.4)) * (1 - brake)
	local bank = 1.24 * math.sin(6.7 * u) - 2.85 * u + 0.45 * math.sin(12.1 * u)
	local lens = 1 + 0.62 * (1 - smooth(t, 3.1, 3.86)) + 0.44 * smooth(t, 4.23, 4.91) - 0.44 * brake
	return aim, bank, lens
end

-- Perspective flight. Each star accelerates toward the lens as its depth
-- approaches zero. The vanishing point moves and rolls with the camera.
local function cosmos(root: Frame, rng: Random)
	local field = layer(root, "DeepSpace", 1)
	local haze = image(field, FOG, 1, BLUE)
	local cloud = image(field, Icons.SummonGalaxy, 2, rgb(121, 147, 255))
	local distant = image(field, space.galaxy.image, 3)
	local objects = {}
	for i = 1, 14 do
		local src = galaxies[1 + (i - 1) % #galaxies]
		local body = image(field, src, 5)
		-- The recruit menu's own galaxy can fly past while the battle art streams.
		local fallback = image(body, Icons.SummonGalaxy, 1, if i % 2 == 0 then ICE else WHITE)
		fallback.Size = UDim2.fromScale(1, 1)
		local blast = image(field, space.starBurst.image, 6)
		table.insert(objects, {
			body = body,
			fallback = fallback,
			blast = blast,
			angle = i * 2.39,
			pass = 3.43 + (i - 1) * 0.188,
			width = rng:NextNumber(84, 163),
			aspect = if src == planet.earth.image then 1 else rng:NextNumber(0.45, 0.82),
		})
	end
	local stars = {}
	for i = 1, 146 do
		local star = image(field, if i % 3 == 0 then goldenSpark elseif i % 2 == 0 then space.star.image else comet, 4)
		star.Name = "Stardust"
		table.insert(
			stars,
			{ star = star, angle = i * 2.39996, depth = rng:NextNumber(), speed = rng:NextNumber(0.65, 1.3) }
		)
	end
	return function(t: number)
		field.Visible = t >= 3
		if not field.Visible then
			return
		end
		local u = ramp(t, 3.04, 5.97)
		local slow = smooth(t, 5.31, 5.96)
		local wake = smooth(t, 6.94, 7.44)
		local pulse = ramp(t, 6.9, 7.08) * (1 - ramp(t, 7.08, 7.88))
		local time = math.min(t, 6.05) + math.max(0, t - 6.94)
		local aim, bank, lens = flight(t)
		local impact = smooth(t, 6.05, 6.36) * (1 - smooth(t, 6.96, 7.48))
		local roll = bank + 0.08 * time + impact * 0.53
		local depth = lens + impact * 0.9 + pulse * 1.45
		haze.Position = pos(aim * 0.26)
		haze.Size = size(1360, 915)
		haze.ImageTransparency = 0.22 + slow * 0.25 - wake * 0.38
		cloud.Position = pos(aim * 0.45)
		cloud.Size = size(872 * depth, 710 * depth)
		cloud.Rotation = math.deg(roll * 0.48)
		cloud.ImageTransparency = 0.44 + slow * 0.5 - wake * 0.74
		distant.Position = pos(aim * 0.78)
		distant.Size = size((453 + 300 * u) * depth, (296 + 133 * u) * depth)
		distant.Rotation = math.deg(roll)
		distant.ImageTransparency = 0.49 + 0.43 * slow - 0.58 * wake
		for i, o in objects do
			local z = o.pass - t
			local approaching = z > 0 and z < 1.46
			o.body.Visible = approaching
			o.blast.Visible = approaching and i % 2 == 0 and z < 0.44
			if approaching then
				local perspective = 0.36 * lens / (0.08 + z)
				local w = o.width * perspective
				local location = aim + dir(o.angle + roll + 0.29 * perspective) * (122 * perspective)
				o.body.Position = pos(location)
				o.body.Size = size(w, w * o.aspect)
				o.body.Rotation = math.deg(roll) + o.angle * 25
				local passing = 1 - smooth(z, 0, 0.085)
				o.body.ImageTransparency = math.max(passing, smooth(z, 1, 1.46))
				o.fallback.Visible = not o.body.IsLoaded
				o.fallback.ImageTransparency = o.body.ImageTransparency
				if o.blast.Visible then
					o.blast.Position = pos(location)
					o.blast.Size = size(w * 2.2, w * 1.6)
					o.blast.ImageTransparency = math.max(passing, ramp(z, 0.14, 0.44))
				end
			end
		end
		local speed = (1 - slow) * (0.35 + u * 1.2) + pulse
		local travel = u * 1.35 + u ^ 2 * 1.85 + 1.6 * wake + math.max(0, t - 7.45) * 0.045
		for i, s in stars do
			local p = (s.depth + travel * s.speed) % 1
			local theta = s.angle + roll
			local radius = (26 + 48 * p / (1.1 - p)) * lens
			local f = s.star
			local stretch = speed * radius
			local px = if i % 5 == 0 then 5 else 3.5
			local length = px + stretch * (if i % 3 == 0 then 0.095 elseif i % 2 == 0 then 0.135 else 0.28)
			f.Position = pos(aim + dir(theta) * radius)
			f.Rotation = math.deg(theta)
			f.Size = size(length, px + math.min(9, stretch * 0.031))
			f.ImageTransparency = 1 - ramp(p, 0, 0.21) * (0.46 + 0.53 * math.sin(theta + time) ^ 2)
		end
	end
end

local function coronation(root: Frame)
	local crown = layer(root, "Corona", 2)
	local flare = image(crown, space.starBurst.image, 1)
	local sun = image(crown, Icons.Pets.Sunburst, 2, GOLD)
	local rays = {}
	for i = 1, 26 do
		local img = image(crown, if i % 3 == 0 then comet else goldenSpark, 3)
		table.insert(rays, img)
	end
	local ring = image(crown, Icons.ShockwaveRing, 4, GOLD)
	local shine = image(crown, GLOW, 5, WHITE)
	local stars = {}
	for _ = 1, 7 do
		local spark = image(crown, Icons.Pets.CrackBurst, 6, LEMON)
		table.insert(stars, spark)
	end
	return function(t: number)
		crown.Visible = t >= 6.9
		if not crown.Visible then
			return
		end
		local age = t - 6.9
		local spread = 1 - (1 - ramp(age, 0, 0.77)) ^ 3
		local pulse = math.sin(age * 3.1)
		local power = 1 - smooth(age, 0.22, 0.91)
		local radius = (129 + power * 124 + 3 * pulse) * spread
		flare.Size = size(7.5 * radius, 4 * radius)
		flare.ImageTransparency = 0.15 + 0.45 * (1 - power)
		sun.Size = size(3.2 * radius, 3.2 * radius)
		sun.Rotation = age * 9
		sun.ImageTransparency = 0.14 + 0.52 * (1 - power)
		for i, ray in rays do
			local angle = i * math.pi / 13 + age * 0.064
			local length = radius * (0.42 + 0.71 * math.sin(i * 12.7) ^ 2 + power * 0.75)
			ray.Position = pos(dir(angle) * (length * 0.57 + radius * 0.78))
			ray.Size = size(length, (if i % 4 == 0 then 26 else 15) * spread)
			ray.Rotation = math.deg(angle)
			ray.ImageTransparency = 0.58 + 0.23 * math.sin(i * 2.3 + age * 4) - 0.29 * power
		end
		ring.Size = size(radius * 1.97, radius * 1.97)
		ring.Rotation = age * 6
		ring.ImageTransparency = 0.26
		shine.Size = size(453 * spread, 360 * spread)
		for i, star in stars do
			local theta = 2 * math.pi * i / 7 - age * 0.18
			star.Position = pos(dir(theta) * (radius * 0.92))
			local width = (17 + 20 * math.sin(theta * 3 + age * 3) ^ 6) * spread
			star.Size = size(width, width)
			star.Rotation = math.deg(theta)
		end
	end
end

local function portrait(root: Frame, heroId: string)
	local card = Sheets.heroes[heroId].card
	local points = eyes[heroId]
	local focus = if points then (points[1] + points[2]) / 2 else card.size * 0.5
	local backdrop = image(root, GLOW, 2, GOLD)
	local hero = MenuKit.portrait("HeroArt", pos(Vector2.zero), size(260, 260), root, false)
	hero.AnchorPoint = V(0.5, 0.5)
	hero.ZIndex = 0
	MenuKit.showArt(hero, heroId, true, true)
	local glints = {}
	for i, point in points or {} do
		local hot = layer(root, "Eye", 8)
		-- Mirrored stepped highlights follow the brow, even on a helmet.
		local sign = if i == 1 then 1 else -1
		for j = -2, 2 do
			local column = layer(hot, "Flame", 1, if math.abs(j) == 2 then GOLD else WHITE)
			column.Size = UDim2.fromScale(0.21, if math.abs(j) == 2 then 0.32 else 0.62)
			column.Position = UDim2.fromScale(0.5 + sign * j * 0.2, 0.5 + math.floor((j + 1) / 2) * 0.27)
		end
		local aura = image(root, goldenSpark, 7)
		local beam = image(root, goldenSpark, 7)
		table.insert(glints, { point = point, hot = hot, aura = aura, beam = beam })
	end
	local function draw(t: number)
		local rise = smooth(t, 5.04, 5.94)
		local close = smooth(t, 6.04, 6.36)
		local release = 1 - (1 - ramp(t, 6.98, 7.48)) ^ 3
		local zoom = close * (1 - release)
		local aim = flight(t)
		local lunge = smooth(t, 5.39, 5.83) * (1 - smooth(t, 5.83, 6.06))
		local recoil = smooth(t, 7.02, 7.32) * (1 - smooth(t, 7.32, 7.64))
		local height = 18 + 201 * rise + 80 * lunge + 858 * zoom - 26 * release - 51 * recoil
		local factor = height / card.size.Y
		local pan = aim * (1 - rise * 0.53) + V(-46, 28) * lunge
		local impact = (1 - smooth(t, 6.98, 7.39)) * ramp(t, 6.95, 7.02)
		pan += V(math.sin(t * 72), math.cos(t * 54)) * (impact * 16)
		local center = (card.size * 0.5 - focus) * factor * zoom + pan + V(0, -6 + release * math.sin(3 * t) * 2)
		backdrop.Position = pos(pan)
		local show = smooth(t, 6.96, 7.22)
		backdrop.Size = size(598 * rise, 480 * rise)
		backdrop.ImageTransparency = 0.28 + 0.33 * zoom
		hero.ZIndex = if t < 5.04 then 0 else 6
		hero.Size = size(height, height)
		hero.Position = pos(center)
		-- Load the portrait behind the opaque space layer during the opening.
		hero.ImageTransparency = if t < 5.04 then 0 else 1 - ramp(t, 5.04, 5.32)
		local open = ramp(t, 6.37, 6.45) * (1 - ramp(t, 6.92, 7.07))
		hero.ImageColor3 = BLACK:Lerp(rgb(67, 45, 28), open):Lerp(WHITE, show)
		for _, eye in glints do
			local p = pos(center + (eye.point - card.size * 0.5) * factor)
			eye.hot.Position = p
			eye.hot.Size = size(25 * open, 14 * open)
			eye.aura.Position = p
			eye.aura.Size = size(62 * open, 57 * open)
			eye.beam.Position = p
			eye.beam.Size = size(268 * open, 12 * open)
		end
	end
	return hero, draw
end

local function titles(root: Frame, heroId: string)
	local function label(name: string, text: string, y: number, height: number, tint: Color3)
		local f =
			Theme.text(name, text, tint, pos(V(0, y)), size(492, height), root, { strokeThickness = 2, zIndex = 10 })
		f.AnchorPoint = V(0.5, 0.5)
		return f
	end
	local title = label("Rarity", "D I V I N E", -142, 26, WHITE)
	local gold = Instance.new("UIGradient")
	gold.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, GOLD),
		ColorSequenceKeypoint.new(0.44, WHITE),
		ColorSequenceKeypoint.new(0.57, LEMON),
		ColorSequenceKeypoint.new(1, GOLD),
	})
	gold.Rotation = 90
	gold.Parent = title
	local name = label("HeroName", string.upper(HeroDefinitions[heroId].name), 118, 24, WHITE)
	local outcome = label("Outcome", "BAG > HEROES", 144, 12, LEMON)
	local left = image(root, Icons.DivineStar, 10)
	local right = image(root, Icons.DivineStar, 10)
	return function(t: number)
		local appear = smooth(t, 7.25, 7.58)
		title.Visible = t >= 7.25
		title.Position = pos(V(0, -142 - 40 * (1 - appear)))
		for i, icon in { left, right } do
			icon.Position = pos(V((if i == 1 then -1 else 1) * (174 - 65 * appear), -142))
			icon.Size = size(34 * appear, 34 * appear)
			icon.Rotation = 14 * t
		end
		name.Visible = t >= 7.45
		name.Position = pos(V(0, 118 + 32 * (1 - smooth(t, 7.45, 7.67))))
		outcome.Visible = t >= 7.71
	end
end

-- Trigger off the same clock as the screen, including the silent pause before impact.
local cues = {
	{ 0.25, "prog_banner_slam", 0.51, 0.74 },
	{ 0.49, "prog_banner_slam", 0.63, 0.44 },
	{ 1.10, "prog_banner_slam", 0.51, 0.89 },
	{ 1.34, "prog_banner_slam", 0.63, 0.53 },
	{ 1.91, "hatch_crack_rumble", 0.68, 1.08 },
	{ 2.23, "hatch_coil_zap", 0.84, 0.79 },
	{ 2.54, "hatch_crack_rumble", 0.94, 1.05 },
	{ 2.76, "emblem_secret_implode", 1.17, 0.85 },
	{ 3.06, "emblem_secret_detonate", 0.72, 1.04 },
	{ 3.36, "hatch_coil_zap", 0.64, 0.72 },
	{ 3.97, "summon_charge_rare", 0.72, 0.72 },
	{ 4.39, "summon_charge_epic", 0.8, 0.86 },
	{ 4.79, "summon_charge_big", 0.73, 0.93 },
	{ 5.4, "emblem_secret_implode", 0.61, 0.82 },
	{ 6.37, "hatch_coil_zap", 0.81, 0.64 },
	{ 6.96, "summon_burst_divine", 0.9, 1 },
	{ 7.49, "reveal_outcome_new", 0.92, 0.7 },
}

function DivineReveal.create(parent: Frame, heroId: string): (number) -> boolean
	local rng = Random.new(702)
	local dark = layer(parent, "Space", 1, rgb(2, 3, 14))
	dark.Size = UDim2.fromScale(4, 4)
	local drawGlass = fracture(parent, rng)
	local drawSpace = cosmos(parent, rng)
	local drawShards = fragments(parent, rng)
	local drawCrown = coronation(parent)
	local art, drawHero = portrait(parent, heroId)
	local drawTitles = titles(parent, heroId)
	local flash = layer(parent, "Supernova", 9, WHITE)
	flash.Size = UDim2.fromScale(4, 4)
	local nextCue = 1
	local delay = 0
	local previous = 0
	return function(seconds: number)
		-- Stretch the flight by up to three seconds for a slow card download.
		-- Keep the stars moving and the sound cues on the same timeline.
		if not art.IsLoaded and previous - delay >= 3.43 and previous - delay < 5.04 then
			delay = math.min(3, delay + (seconds - previous) * 0.67)
		end
		previous = seconds
		local t = seconds - delay
		while nextCue <= #cues do
			local cue = cues[nextCue]
			local at = cue[1] :: number
			if t < at then
				break
			end
			if t - at < 0.24 then
				Sound.play(
					cue[2] :: string,
					{ reveal = parent, force = true, pitch = cue[3] :: number, volume = cue[4] :: number }
				)
			end
			nextCue += 1
		end
		drawGlass(t)
		drawSpace(t)
		drawShards(t)
		drawHero(t)
		drawCrown(t)
		drawTitles(t)
		local breakFlash = ramp(t, 3.01, 3.09) * (1 - ramp(t, 3.09, 3.32))
		local blast = ramp(t, 6.92, 7.01) * (1 - ramp(t, 7.01, 7.26))
		flash.BackgroundColor3 = if t < 4 then LEMON else WHITE
		flash.BackgroundTransparency = 1 - math.max(0.82 * breakFlash, blast)
		return t >= 8
	end
end

return DivineReveal
