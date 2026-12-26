--!strict
-- The Last Decree. A 960 x 540 animation gate with extra scenery at the sides.
-- Follow the star from the seated Emperor's open palm to the event board.
local Set = require(script.Parent.EmperorSet)
local Theme = require(script.Parent.SuperheroTheme)
local Sheets = require(game:GetService("ReplicatedStorage").Features.Sprites.SpriteSheets)
local boss = Sheets.enemies.EmperorGodBoss
local fx = boss.ultimateEffects
local spell = Sheets.heroes.EmperorGod.ultimateEffects
local arena = Sheets.backgrounds.EmperorGodMap
local throneArt = { image = "rbxassetid://110694276651960", size = Vector2.new(1254, 1254) }
local courtArt = { image = "rbxassetid://97785242316552", size = Vector2.new(1942, 809) }
local earth = { image = "rbxassetid://133271341750650", size = Vector2.new(1254, 1254) }
local abyss = Sheets.backgrounds.CelestialZyraanMap
local meteor = Sheets.heroes.EbonyMao.ultimateEffects.rock
local spark = "rbxasset://textures/particles/sparkles_main.dds"
local center = Vector2.new(0.5, 0.5)
local px = UDim2.fromOffset
local rgb = Color3.fromRGB
local white, gold, ink = Color3.new(1, 1, 1), rgb(255, 184, 34), rgb(5, 4, 12)

local Film = {}
-- Shared edit points in seconds. Audio follows the same cuts even when a shot is extended.
local beat = table.freeze({
	court = 1.28,
	eye = 1.6,
	pull = 1.94,
	charge = 3.93,
	focus = 4.83,
	surge = 5.83,
	release = 6.72,
	flight = 7.04,
	pierce = 8.10,
	landing = 9.18,
	slam = 9.52,
	title = 10.17,
	logo = 10.73,
	glint = 12.38,
	fade = 14,
	black = 14.62,
})
Film.beat = beat
Film.duration = 15

Film.images = {
	arena.image,
	throneArt.image,
	courtArt.image,
	earth.image,
	meteor.image,
	abyss.image,
	fx.comet.image,
	spell.quake.image,
	spell.pillarA.image,
	spell.pillarB.image,
	spell.pillarC.image,
	spell.chunk.image,
	spell.fireRing.image,
	fx.sealGrand.image,
	fx.ringBurst.image,
	fx.starburst.image,
	fx.sunburst.image,
	spell.ground.image,
	spell.boltA.image,
	spell.boltB.image,
}
local function ramp(t: number, start: number, length: number): number
	return math.clamp((t - start) / length, 0, 1)
end

local function out(p: number): number
	return 1 - (1 - p) ^ 3
end

local function frame(parent: Instance, name: string, z: number, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.AnchorPoint = center
	f.BackgroundColor3 = color or ink
	f.BackgroundTransparency = if color then 0 else 1
	f.ZIndex = z
	f.Parent = parent
	return f
end

local function flare(parent: Instance, name: string, z: number, tint: Color3): ImageLabel
	local f = Instance.new("ImageLabel")
	f.Name = name
	f.Image = spark
	f.BackgroundTransparency = 1
	f.ImageColor3 = tint
	f.ZIndex = z
	f.AnchorPoint = center
	f.Parent = parent
	return f
end

local function put(object: GuiObject, x: number, y: number, w: number, h: number)
	object.Position = px(x, y)
	object.Size = px(w, h)
end

-- Draw the headline as pixel strokes so it scales past TextScaled's 100 px ceiling.
-- Each stroke is a rectangle (left, top, width, height) on a 7 by 9 grid.
local letters: { [string]: { { number } } } = {
	M = { { 0, 0, 2, 9 }, { 5, 0, 2, 9 }, { 2, 1, 1, 3 }, { 4, 1, 1, 3 }, { 3, 2, 1, 3 } },
	O = { { 0, 1, 2, 7 }, { 5, 1, 2, 7 }, { 1, 0, 5, 2 }, { 1, 7, 5, 2 } },
	S = { { 1, 0, 6, 2 }, { 0, 1, 2, 3 }, { 1, 3.5, 5, 2 }, { 5, 5, 2, 3 }, { 0, 7, 6, 2 } },
	A = { { 0, 2, 2, 7 }, { 5, 2, 2, 7 }, { 1, 1, 1, 1 }, { 5, 1, 1, 1 }, { 2, 0, 3, 2 }, { 2, 4, 3, 2 } },
	Y = { { 0, 0, 2, 3 }, { 5, 0, 2, 3 }, { 1, 3, 2, 1.5 }, { 4, 3, 2, 1.5 }, { 2.5, 4, 2, 5 } },
	D = { { 0, 0, 2, 9 }, { 2, 0, 3.5, 2 }, { 2, 7, 3.5, 2 }, { 4.5, 1, 1.5, 2 }, { 4.5, 6, 1.5, 2 }, { 5, 2, 2, 5 } },
}

local function logo(parent: Frame, text: string, top: number, w: number, h: number)
	local sx, sy = w / (#text * 8 - 1), h / 9
	local function metal(y: number): Color3
		return if y < 4.5
			then white:Lerp(rgb(255, 221, 108), y / 4.5)
			else rgb(233, 139, 17):Lerp(rgb(255, 234, 137), (y - 4.5) / 4.5)
	end
	local strokes = {}
	for i = 1, #text do
		local left = (460 - w) / 2 + (i - 1) * 8 * sx
		for _, rect in letters[string.sub(text, i, i)] do
			local x, y, width, height = rect[1], rect[2], rect[3], rect[4]
			local cx, cy = left + (x + width / 2) * sx, top + (y + height / 2) * sy
			local back = frame(parent, "Relief", 2, rgb(105, 47, 8))
			put(back, cx, cy + 5, width * sx + 1, height * sy + 1)
			local face = frame(parent, "Gold", 3, white)
			put(face, cx, cy, width * sx + 1, height * sy + 1)
			-- Reflect a moving sliver of light only inside the raised letter faces.
			local sheen = frame(parent, "Sheen", 4, white)
			put(sheen, cx, cy, width * sx + 1, height * sy + 1)
			table.insert(strokes, { face = face, back = back, sheen = sheen, x = cx + (cy - top) * 0.42 })
			if y < 4.5 and y + height > 4.5 then
				local edge = (4.5 - y) / height
				local gradient = Instance.new("UIGradient")
				gradient.Rotation = 90
				gradient.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, metal(y)),
					ColorSequenceKeypoint.new(edge - 0.01, metal(4.49)),
					ColorSequenceKeypoint.new(edge, metal(4.5)),
					ColorSequenceKeypoint.new(1, metal(y + height)),
				})
				gradient.Parent = face
			else
				Theme.gradient(face, metal(y), metal(y + height))
			end
		end
	end
	return function(t: number)
		local age = t - beat.logo
		local appear = ramp(age, 0, 0.21)
		local light = (age - 0.58) * 622 - 60
		parent.Visible = age >= 0
		if parent.Visible then
			for _, stroke in strokes do
				stroke.face.BackgroundTransparency = 1 - appear
				stroke.back.BackgroundTransparency = 1 - appear
				stroke.sheen.BackgroundTransparency = 1 - 0.76 * math.max(0, 1 - math.abs(light - stroke.x) / 64) ^ 2
			end
		end
	end
end

local function smooth(p: number): number
	return p * p * (3 - 2 * p)
end

local function title(parent: Instance)
	local plaque = frame(parent, "Title", 20)
	put(plaque, 269, 270, 460, 300)
	local headline = frame(plaque, "DOOMSDAY", 2)
	put(headline, 230, 150, 460, 300)
	local drawLogo = logo(headline, headline.Name, 83, 450, 90)
	local zoom = Instance.new("UIScale")
	zoom.Parent = headline
	local edition = Theme.text(
		"Edition",
		"- EMPEROR GOD EDITION",
		rgb(255, 244, 218),
		px(6, 202),
		px(448, 38),
		plaque,
		{ strokeThickness = 1 }
	)
	local event = Theme.text(
		"Event",
		"LIMITED EVENT",
		rgb(255, 238, 195),
		px(120, 21),
		px(220, 30),
		plaque,
		{ strokeThickness = 1 }
	)
	local rules = {}
	for _, side in { -1, 1 } do
		local rule = frame(plaque, "Rule", 1, gold)
		put(rule, 230 + side * 162, 36, 76, 2)
		local gem = frame(plaque, "Finial", 2, gold)
		gem.Rotation = 45
		put(gem, 230 + side * 207, 36, 10, 10)
		local base = frame(plaque, "Rule", 1, gold)
		table.insert(rules, { side = side, base = base, rule = rule, gem = gem })
	end
	local crest = frame(plaque, "Crest", 2, gold)
	crest.Rotation = 45
	put(crest, 230, 277, 17, 17)
	local glint = flare(plaque, "Glint", 4, rgb(255, 242, 168))
	put(glint, 230, 277, 90, 90)
	local function opacity(label: TextLabel, alpha: number)
		label.TextTransparency = 1 - alpha
		local outline = label:FindFirstChildOfClass("UIStroke")
		if outline then
			outline.Transparency = 1 - alpha
		end
	end
	return function(t: number)
		plaque.Visible = t >= beat.title
		if not plaque.Visible then
			return
		end
		local lead = out(ramp(t, beat.title + 0.14, 0.55))
		local hit = out(ramp(t, beat.logo, 0.52))
		local subtitle = smooth(ramp(t, beat.logo + 0.43, 0.53))
		opacity(event, lead)
		opacity(edition, subtitle)
		edition.Position = px(6, 202 + 13 * (1 - subtitle))
		zoom.Scale = 1 + 0.105 * (1 - hit)
		headline.Position = px(230, 150 + 6 * (1 - hit))
		drawLogo(t)
		for _, line in rules do
			local side = line.side
			put(line.rule, 230 + side * (124 + 38 * lead), 36, 76 * lead, 2)
			put(line.gem, 230 + side * (124 + 83 * lead), 36, 10 * lead, 10 * lead)
			put(line.base, 230 + side * (21 + 69 * subtitle), 277, 138 * subtitle, 2)
		end
		crest.Size = px(17 * subtitle, 17 * subtitle)
		local shine = math.max(0, 1 - math.abs(t - beat.glint) / 0.48)
		glint.ImageTransparency = 1 - shine
		glint.Rotation = t * 95
		glint.Size = px(136 * shine, 136 * shine)
	end
end

local function gradient(f: GuiObject, points: { NumberSequenceKeypoint })
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new(points)
	g.Parent = f
	return g
end

local function art(parent: Frame, piece: Sheets.Image, name: string, z: number)
	local label = flare(parent, name, z, white)
	label.Image = piece.image
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	return label
end

local function insert(parent: Frame, name: string, z: number)
	local layer = frame(parent, name, z)
	layer.Size = px(0, 0)
	local scale = Instance.new("UIScale")
	scale.Parent = layer
	return layer, scale
end

-- The camera races after the star, then crosses its path on contact.
-- Keep the globe separate from the star field so it can fill the lens on approach.
local rayWidth = { 0.065, 0.19, 0.46 }
local rayFade = { 0, 0.38, 0.73 }
local function flight(lens: Frame)
	local layer = frame(lens, "Flight", 15, ink)
	put(layer, 480, 270, 0, 0)
	local k = NumberSequenceKeypoint.new
	local night = frame(layer, "Night", 0, ink)
	-- A second, slower layer keeps the near asteroids readable at speed.
	local haze = art(layer, abyss, "Nebula", 2)
	haze.ImageRectOffset = Vector2.new(312, 0)
	haze.ImageRectSize = Vector2.new(514, 256)
	haze.ImageColor3 = rgb(68, 153, 235)
	local world = art(layer, earth, "World", 2)
	local comet = art(layer, fx.comet, "Comet", 6)
	local core = flare(layer, "Blaze", 7, gold)
	local beam = frame(layer, "Beam", 4, white)
	local trail = frame(layer, "Tail", 3, gold)
	local bloom = frame(layer, "Afterglow", 2, rgb(255, 97, 32))
	for _, ray in { beam, trail, bloom } do
		gradient(ray, { k(0, 1), k(0.45, 0), k(1, 0) })
	end
	local crack = art(layer, fx.starburst, "Fracture", 8)
	local shock = art(layer, fx.ringBurst, "Wave", 5)
	local arcs = {}
	local shards = {}
	local streaks = {}
	for i = 1, 5 do
		arcs[i] = art(layer, if i % 2 == 0 then spell.boltA else spell.boltB, "Lightning", 5)
	end
	for i = 1, 38 do
		local rock = art(layer, meteor, "Meteor", if i % 3 == 0 then 10 else 9)
		rock.ImageColor3 = if i % 3 == 0 then rgb(78, 59, 112) else rgb(227, 137, 113)
		shards[i] = rock
		local streak = frame(layer, "Streak", 2, if i % 2 == 0 then gold else white)
		gradient(streak, { k(0, 1), k(1, 0.12) })
		streaks[i] = streak
	end
	return function(t: number, width: number)
		-- Cut away on contact. The Earth never explodes in this sequence.
		layer.Visible = t >= beat.flight and t < beat.pierce
		if not layer.Visible then
			return
		end
		local chase = ramp(t, beat.flight, 1.15)
		local strike = 0
		local burst = 0
		local x, y = -170 + 132 * chase - 63 * burst, -58 + 52 * chase + 4 * burst
		local diameter = 122 + 474 * chase ^ 2.45
		put(night, 0, 0, width, 600)
		local far = math.max(1440, width + 300) + 260 * chase
		put(haze, -85 + 90 * chase, 14, far, far / 2)
		haze.ImageTransparency = 0.58 + 0.26 * out(chase)
		put(world, x, y, diameter, diameter)
		local a = math.rad(15 + 8 * math.sin(math.pi * chase))
		local dx, dy = math.cos(a), math.sin(a)
		local distance = (1 - chase) * (760 - 415 * out(chase))
		local cx, cy = x + dx * distance, y + dy * distance
		local d = 320 - 245 * out(chase)
		comet.Visible = strike == 0
		put(comet, cx + dx * d * 0.16, cy + dy * d * 0.16, d, d * 0.44)
		comet.Rotation = 180 + math.deg(a)
		-- An overexposed filament within a softer, tapering wake. Extend the
		-- leading edge beyond the horizon only once it hits the planet.
		-- Roblox can cull rotated UI by its unrotated bounds. Stop the
		-- tail just past the nearest edge until the beam goes through.
		local edge = math.min((width / 2 - cx) / dx, (270 - cy) / math.max(0.01, dy))
		local length = math.max(0, edge * 1.17)
		local beyond = 0
		local power = 1
		for i, ray in { beam, trail, bloom } do
			local thickness = rayWidth[i] * d * power
			ray.BackgroundTransparency = rayFade[i]
			ray.Rotation = 180 + math.deg(a)
			put(ray, cx + dx * (length - beyond) / 2, cy + dy * (length - beyond) / 2, length + beyond, thickness)
		end
		local glow = d * 1.9
		put(core, cx, cy, glow, glow)
		core.Rotation = 80 * t
		crack.Visible = false
		local hot = 90
		put(crack, x, y, hot, hot)
		crack.Rotation = 15 * burst
		local radius = 0
		put(shock, x, y, radius, radius)
		shock.Visible = false
		shock.ImageTransparency = burst
		for i, bolt in arcs do
			local angle = i * 2.4 + 0.2 * math.sin(math.floor(t * 14) + i)
			local reach = (360 + 100 * (i % 3)) * burst
			bolt.Rotation = math.deg(angle)
			put(bolt, x + math.cos(angle) * reach / 2, y + math.sin(angle) * reach / 2, reach, reach * 0.3)
			bolt.ImageTransparency = 1
		end
		for i, rock in shards do
			local u = (i * 0.317 + chase * (0.6 + i % 4 * 0.23)) % 1
			local angle = i * 2.4 + 0.35 * chase
			local ax, ay = math.cos(angle), math.sin(angle)
			local r = 51 + u ^ 3 * 740
			local dash = streaks[i]
			dash.Rotation = math.deg(angle)
			dash.BackgroundTransparency = math.min(1, 0.2 + 0.49 * (1 - u) + burst)
			put(dash, x + ax * r, y + ay * r, 5 + 220 * u ^ 3, 1 + i % 3)
			local size = 83 * u ^ 3
			rock.Rotation = i * 37 + t * (57 + i)
			put(rock, x + ax * r, y + ay * r + strike ^ 2 * 76, size, size * (0.54 + i % 3 * 0.16))
		end
	end
end

-- One projectile across the tracking shot and the cut back to the team.
-- Coordinates are relative to the center of the film, like Flight.
local function beamTravel(lens: Frame)
	local layer = frame(lens, "BeamTravel", 14)
	put(layer, 480, 270, 0, 0)
	local night = frame(layer, "Night", 0, ink)
	local haze = art(layer, abyss, "Nebula", 2)
	haze.ImageRectOffset = Vector2.new(312, 0)
	haze.ImageRectSize = Vector2.new(514, 256)
	haze.ImageColor3 = rgb(68, 153, 235)
	local tail = frame(layer, "TravelTail", 3, gold)
	local beam = frame(layer, "TravelBeam", 4, white)
	local bloom = frame(layer, "TravelBloom", 2, rgb(255, 97, 32))
	local core = flare(layer, "TravelCore", 8, gold)
	local comet = art(layer, fx.comet, "TravelComet", 6)
	for _, ray in { beam, tail, bloom } do
		gradient(ray, {
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.45, 0),
			NumberSequenceKeypoint.new(1, 0),
		})
	end
	local streaks = {}
	for i = 1, 32 do
		local streak = frame(layer, "TravelStreak", if i % 3 == 0 then 13 else 5, if i % 4 == 0 then white else gold)
		table.insert(streaks, streak)
	end
	return function(t: number, width: number)
		-- Render behind Flight's opaque sky before the switch so the first
		-- visible frame already has the nebula and the comet textures.
		layer.Visible = t >= beat.pierce - 0.18 and t < beat.slam
		if not layer.Visible then
			return
		end
		local tracking = t < beat.landing
		night.Visible = tracking
		haze.Visible = tracking
		local start, finish, p, diameter
		if tracking then
			local u = ramp(t, beat.pierce, beat.landing - beat.pierce)
			p = u * (0.72 + 0.28 * u)
			local span = width - 48
			start = Vector2.new(span * 0.26, -137)
			finish = Vector2.new(-span * 0.19, 108)
			diameter = 176 + 83 * p
			-- Cover both sides of the pan, including camera shake at the cut.
			local far = math.max(1440, width + 180)
			put(night, 0, 0, width, 600)
			put(haze, -66 + 132 * p, 28 - 56 * p, far, far * 256 / 514)
			haze.ImageTransparency = 0.55 + 0.12 * p
		else
			local u = ramp(t, beat.landing, beat.slam - beat.landing)
			p = u * (0.58 + 0.42 * u)
			start = Vector2.new(352, -146)
			finish = Vector2.new(0, 100)
			diameter = 145 + 48 * p
		end

		-- The sprite faces right at zero rotation. Place its wake strictly
		-- behind the luminous center along the opposite of the shot's motion.
		local head = start:Lerp(finish, p)
		local direction = (finish - start).Unit
		local angle = math.deg(math.atan2(direction.Y, direction.X))
		local length = math.min((head.Y + 270) / direction.Y, (width / 2 - head.X) / -direction.X) * 1.18
		local mid = head - direction * (length / 2)
		for i, ray in { beam, tail, bloom } do
			ray.BackgroundTransparency = rayFade[i]
			ray.Rotation = angle
			put(ray, mid.X, mid.Y, length, rayWidth[i] * diameter)
		end
		local centerPoint = head - direction * (diameter * 0.16)
		put(comet, centerPoint.X, centerPoint.Y, diameter, diameter * 0.44)
		comet.Rotation = angle
		local size = diameter * 1.44
		put(core, head.X, head.Y, size, size)
		core.Rotation = t * 80
		core.ImageTransparency = 0.08
		for i, streak in streaks do
			streak.Visible = tracking
			if tracking then
				local u = (i * 0.271 + p * (0.8 + i % 3 * 0.22)) % 1
				local a = i * 2.4
				local radius = 80 + u ^ 2 * 650
				put(streak, head.X + math.cos(a) * radius, head.Y + math.sin(a) * radius, 4 + 90 * u, 1 + i % 3)
				streak.Rotation = math.deg(a)
				streak.BackgroundTransparency = 0.22 + 0.78 * (2 * u - 1) ^ 2
			end
		end
	end
end
-- Film the active formation on a private copy of the event board. Only the
-- sprite layers react to the decree. Nothing here touches the battle state.
local function board(lens: Frame, team: { string })
	local layer, zoom = insert(lens, "Board", 7)
	layer.Size = px(0, 0)
	local quake = art(layer, spell.quake, "Quake", 2)
	local after = art(layer, spell.fireRing, "Scorch", 2)
	local fighters = {}
	local strikes = {}
	local positions = { { 414, 366 }, { 333, 426 }, { 237, 366 }, { 155, 426 } }
	local pillars = { spell.pillarA, spell.pillarB, spell.pillarC }
	for i, point in positions do
		local target = art(layer, spell.ground, "Target" .. i, 2)
		local pillar = art(layer, pillars[(i - 1) % 3 + 1], "Pillar" .. i, 7)
		table.insert(strikes, { target = target, pillar = pillar, x = point[1], y = point[2] })
	end
	for i, id in team do
		local sheet = Sheets.heroes[id]
		if sheet and positions[i] and sheet.images[1] ~= "" then
			local node =
				art(layer, { image = sheet.images[1], size = sheet.cellSize }, "Slot" .. i, if i % 2 == 1 then 3 else 5)
			node.ImageRectSize = sheet.cellSize
			local mark = positions[i]
			table.insert(fighters, { sprite = node, sheet = sheet, x = mark[1], y = mark[2], slot = i })
		end
	end
	local debris = {}
	for _ = 1, 20 do
		local chip = art(layer, spell.chunk, "Fragment", 8)
		table.insert(debris, chip)
	end
	return function(t: number)
		local opening = t < beat.court
		layer.Visible = opening or (t >= beat.landing and t < beat.title)
		if not layer.Visible then
			return
		end
		local push = if opening then ramp(t, 0, beat.court) ^ 2 else 0
		zoom.Scale = if opening then 1.26 + push * 0.68 else 1.18 - 0.13 * out(ramp(t, beat.slam, 0.42))
		-- Hold the midpoint of the four marks on the centerline as the camera recoils.
		layer.Position = px(480 - 285 * zoom.Scale, if opening then 282 - 317 * zoom.Scale else 393 - 393 * zoom.Scale)
		local lock = out(ramp(t, beat.landing - 0.08, 0.32))
		local impact = ramp(t, beat.slam, 1.4)
		local pulse = out(ramp(t, beat.slam, 0.52))
		local d = lock * (420 + 38 * math.sin(10 * t)) + 670 * pulse
		put(quake, 284, 398, d, d * 0.29)
		quake.Visible = t >= beat.landing
		quake.ImageTransparency = if impact > 0 then pulse else 0.64 - 0.44 * ramp(t, beat.landing, 0.34)
		after.Visible = t >= beat.slam
		put(after, 284, 320, 546 + 142 * pulse, 252 + 72 * pulse)
		after.ImageTransparency = 0.12 + 0.74 * impact
		for i, node in strikes do
			local warning = out(ramp(t, beat.landing - 0.1 + 0.036 * i, 0.18))
			local hit = ramp(t, beat.slam - 0.01 + 0.042 * (i - 1), 0.68)
			local peak = out(ramp(hit, 0, 0.19)) * (1 - smooth(ramp(hit, 0.34, 0.66)))
			node.target.Visible = warning > 0
			node.target.ImageTransparency = 0.08 + 0.84 * hit
			put(node.target, node.x, node.y, 138 * warning, 38 * warning)
			node.pillar.Visible = hit > 0 and hit < 1
			local height = (349 + i % 2 * 95) * peak
			put(node.pillar, node.x, node.y - height * 0.46, 188 * peak, height)
		end
		for _, fighter in fighters do
			local i = fighter.slot
			local hit = ramp(t, beat.slam - 0.01 + 0.042 * (i - 1), 0.87)
			local sprite, sheet = fighter.sprite, fighter.sheet
			local pose = if hit > 0
				then sheet.hit or sheet.idle[1]
				else sheet.idle[math.floor(t * 4 + i) % #sheet.idle + 1]
			local cell = (pose - 1) % sheet.perImage
			sprite.ImageRectOffset = Vector2.new(
				cell % sheet.columns * sheet.cellSize.X,
				math.floor(cell / sheet.columns) * sheet.cellSize.Y
			)
			local height = if i % 2 == 1 then 123 else 139
			local scale = height / sheet.bodySize.Y
			local air = 4 * hit * (1 - hit)
			local x = fighter.x + (if i < 3 then 1 else -1) * out(hit) * (80 + i * 18)
			local y = fighter.y - air * (122 + i % 2 * 71)
			put(sprite, x, y - sheet.cellSize.Y * scale / 2, sheet.cellSize.X * scale, sheet.cellSize.Y * scale)
			sprite.Rotation = (if i < 3 then 1 else -1) * hit * (56 + i * 9)
			sprite.ImageTransparency = smooth(ramp(hit, 0.35, 0.47))
			sprite.ImageColor3 = white:Lerp(rgb(255, 172, 46), out(ramp(hit, 0, 0.14)))
		end
		for i, chip in debris do
			local p = ramp(t, beat.slam + i % 5 * 0.033, 0.64 + i % 4 * 0.11)
			chip.Visible = p > 0 and p < 1
			if chip.Visible then
				local x = 286 + math.sin(i * 17) * (124 + 285 * p)
				local y = 396 - (165 + i % 7 * 37) * 4 * p * (1 - p) + 50 * p
				local size = (11 + i % 5 * 7) * (1 - p * p)
				put(chip, x, y, size, size)
				chip.Rotation = 70 * i + p * 427
			end
		end
	end
end

local function particles(lens: Frame)
	local dust = {}
	local rng = Random.new(1729)
	for i = 1, 70 do
		local dot = frame(lens, "Embers", if i % 3 == 0 then 13 else 5, if i % 4 == 0 then white else gold)
		table.insert(dust, {
			node = dot,
			x = rng:NextNumber(-320, 1280),
			y = rng:NextNumber(0, 540),
			speed = rng:NextNumber(0.3, 1.4),
			angle = i * 2.4,
		})
	end
	return function(t: number, x: number, y: number)
		local fly = ramp(t, beat.slam, 0.86)
		local gatherStart = beat.charge - 0.34
		local charge = ramp(t, gatherStart, beat.release - 0.18 - gatherStart)
		local drift = out(ramp(t, beat.logo, 1.1))
		local inFlight = t >= beat.flight and t < beat.landing
		for i, mote in dust do
			local dot = mote.node
			dot.ZIndex = if inFlight then 16 elseif i % 3 == 0 then 13 else 5
			local d = math.round(3 * mote.speed)
			if inFlight then
				local p = (mote.speed + t * 0.52) % 1
				local radius = 120 + 620 * p
				put(dot, 373 + math.cos(mote.angle) * radius, 253 + math.sin(mote.angle) * radius, d, d)
				dot.Rotation = 0
				dot.BackgroundTransparency = 0.38 + 0.61 * (2 * p - 1) ^ 2
			elseif (fly > 0 and t < beat.title) or (drift > 0 and drift < 1) or (charge > 0 and charge < 1) then
				local inward = t < beat.flight
				local p = if inward then 1 - charge elseif t < beat.title then (fly * 1.65 + mote.speed) % 1 else drift
				local r = (if inward then 50 else 110) + p * 520 * mote.speed
				local a = mote.angle + (if inward then p * 1.4 else 0)
				dot.Rotation = math.deg(a)
				put(
					dot,
					x + math.cos(a) * r,
					y + math.sin(a) * r,
					d + (if inward then 42 else 160) * p * (1 - p) * mote.speed * 2,
					d
				)
				dot.BackgroundTransparency = if t >= beat.title then 0.35 + 0.65 * drift else 0.18 + 0.7 * p
			else
				dot.Rotation = 0
				put(
					dot,
					math.floor(mote.x + 18 * math.sin(i + t)),
					math.floor((mote.y - 64 * t * mote.speed) % 540),
					d,
					d
				)
				dot.BackgroundTransparency = 0.48 + 0.37 * math.sin(i + t * 2)
			end
		end
	end
end

function Film.build(root: Frame, shake: boolean, flashes: boolean, team: { string }?): (number) -> ()
	local stage = frame(root, "Courtyard", 1, ink)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromScale(1, 1)
	stage.ClipsDescendants = true
	local lens, scale = insert(stage, "Lens", 1)
	local map = art(lens, arena, "Citadel", 1)
	local shade = frame(lens, "Edges", 2, ink)
	local vignette = frame(lens, "Falloff", 17, ink)
	local key = NumberSequenceKeypoint.new
	gradient(shade, { key(0, 0), key(0.32, 0.94), key(0.68, 0.94), key(1, 0) })
	gradient(vignette, { key(0, 0.12), key(0.27, 1), key(0.73, 1), key(1, 0.12) }).Rotation = 90
	local shafts = {}
	for i, w in { 154, 28, 76, 254 } do
		local ray = frame(lens, "Skylight", 3, rgb(255, 244, 198))
		gradient(ray, { key(0, 1), key(0.48, 0.12), key(1, 1) })
		ray.Rotation = 27
		shafts[i] = { node = ray, width = w, offset = ({ -295, -191, -113, 256 })[i] }
	end
	local court = art(lens, courtArt, "MarbleCourt", 1)
	local throne = art(lens, throneArt, "Throne", 6)
	local eye = flare(lens, "Eyes", 9, gold)
	local shine = frame(lens, "Light", 8, white)
	gradient(shine, { key(0, 1), key(0.5, 0), key(1, 1) })
	local glimmer = flare(lens, "Crown", 8, gold)
	local aura = flare(lens, "Corona", 3, gold)
	-- The palm and chair share one sprite. Draw the entire seal over it.
	local halo = art(lens, fx.sealGrand, "Verdict", throne.ZIndex + 1)
	local trail = frame(lens, "LaunchTrail", 8, rgb(255, 154, 33))
	local filament = frame(lens, "LaunchCore", 8, white)
	for _, ray in { trail, filament } do
		gradient(ray, { key(0, 0), key(0.65, 0.12), key(1, 1) })
	end
	local gates = {}
	for _, s in { -1, 1 } do
		local gate, zoom = insert(lens, "Gate", 14)
		Set.gate(gate, s)
		table.insert(gates, { layer = gate, scale = zoom, side = s })
	end
	local drawFlight = flight(lens)
	local drawTravel = beamTravel(lens)
	local drawBoard = board(lens, team or {})
	local moving = particles(lens)
	local bolts = { art(lens, spell.boltA, "Arc", 8), art(lens, spell.boltB, "Arc", 8) }
	local ring = art(lens, fx.ringBurst, "Shock", 8)
	local core = art(lens, fx.sunburst, "Star", 9)
	local flareUp = flare(lens, "Power", 10, gold)
	local nova = art(lens, fx.starburst, "Decree", 11)
	local mask = frame(lens, "TitleShade", 16, ink)
	gradient(mask, { key(0, 0), key(0.68, 0.1), key(1, 1) })
	local drawTitle = title(lens)
	local flash = frame(lens, "Impact", 24, white)
	local top, bottom = frame(lens, "Top", 26, ink), frame(lens, "Bottom", 26, ink)
	local fade = frame(root, "Fade", 2, ink)
	fade.Position = UDim2.fromScale(0.5, 0.5)
	fade.Size = UDim2.fromScale(1, 1)

	return function(t: number)
		local size = root.AbsoluteSize
		local z = math.max(0.01, math.min(size.X / 960, size.Y / 540))
		local width = math.max(960, size.X / z) + 48
		scale.Scale = z
		local opening = t < beat.court
		local reveal = t >= beat.court and t < beat.flight
		local charging = reveal and t >= beat.charge
		local firing = reveal and t >= beat.release
		local impact = t >= beat.landing and t < beat.title
		local endCard = t >= beat.title
		local settle = out(ramp(t, beat.title, 1.25))
		local function kick(at: number, duration: number)
			return if t >= at then (1 - ramp(t, at, duration)) ^ 2 else 0
		end
		local approach = smooth(ramp(t, beat.pierce, beat.landing - beat.pierce))
		local travelShake = if shake and t >= beat.pierce and t < beat.landing then 1.4 + 4.4 * approach else 0
		local shock = if shake
			then 9 * kick(beat.release, 0.22) + 11 * kick(beat.pierce, 0.36) + 15 * kick(beat.slam, 0.5) + travelShake
			else 0
		lens.Position =
			UDim2.new(0.5, (-480 + shock * math.sin(126 * t)) * z, 0.5, (-270 + shock * math.cos(85 * t)) * z)
		drawBoard(t)
		drawFlight(t, width)
		drawTravel(t, width)
		put(shade, 480, 270, width, 620)
		map.Visible = opening or impact
		local rush = ramp(t, 0, beat.court) ^ 2
		local bg = math.max(width, 1050) * (if opening then 1.15 + 0.65 * rush else 1)
		put(map, 480, if opening then 208 - 75 * rush else 270, bg, bg * 9 / 16)
		map.ImageColor3 = rgb(164, 150, 192)
		local pull = out(ramp(t, beat.pull, 1.69))
		-- Push past the gold rim toward the hand, then drift to the side
		-- to leave negative space along the projectile's path.
		local gather = smooth(ramp(t, beat.charge - 0.35, beat.surge - beat.charge + 0.35))
		local widen = smooth(ramp(t, beat.surge, beat.release - beat.surge))
		local recoil = out(ramp(t, beat.release, beat.flight - beat.release))
		local push = if reveal then gather - 0.58 * widen - 0.31 * recoil else 0
		local power = if reveal then gather * (1 - 0.74 * recoil) else 0
		local hold = ramp(t, beat.title, beat.fade - beat.title)
		court.Visible = reveal or endCard
		put(vignette, 480, 270, width, 540)
		vignette.BackgroundTransparency = if court.Visible then 0.37 else 0.57
		for i, shaft in shafts do
			local ray = shaft.node
			ray.Visible = court.Visible
			if ray.Visible then
				local centerX = if endCard then 721 else 480
				local offset = shaft.offset * (1 + 0.13 * push) + 32 * math.sin(t * 0.52 + i * 0.3)
				put(ray, centerX + offset, 270, shaft.width, 990)
				ray.BackgroundTransparency = 1 - (0.18 + 0.055 * math.sin(t + i)) * (if reveal then pull else settle)
			end
		end
		if court.Visible then
			local ratio = courtArt.size.X / courtArt.size.Y
			local courtWidth = math.max(width, 488 * ratio)
				* (
					if reveal
						then 1.02 + 0.32 * (1 - pull) + 0.19 * push
						else 1.02 + 0.075 * (1 - settle) + 0.024 * hold
				)
			local pan = if reveal then 24 * widen else -11 * hold
			put(court, 480 + 32 * push + pan, 270, courtWidth, courtWidth / ratio)
			court.ImageColor3 = white:Lerp(rgb(65, 67, 103), power)
		end
		shade.BackgroundTransparency = if court.Visible then 0.74 else 0
		for _, door in gates do
			door.layer.Visible = opening
			local close = ramp(t, beat.court - 0.56, 0.56) ^ 2
			door.layer.Position = px(480 + door.side * (130 + (width / 2 + 85) * (1 - close)), 270)
			door.scale.Scale = 5 + 2 * close
		end

		local x, y, d = 480, 270, 0
		local originX, originY = 0, 0
		local ignition = out(ramp(t, beat.eye, 0.18))
		throne.Visible = reveal or endCard
		eye.Visible = reveal and ignition > 0
		shine.Visible = eye.Visible
		glimmer.Visible = throne.Visible
		halo.Visible = charging
		aura.Visible = throne.Visible
		trail.Visible = firing
		filament.Visible = firing
		if throne.Visible then
			-- Track the right pupil of the 1254 px throne art through the pullback.
			-- Zoom in log space so the eye and the throne get equal screen time.
			local side = if endCard then 520 - 60 * settle + 22 * hold else 476 * 11.35 ^ (1 - pull) + 422 * push
			local unit = side / 1254
			local cx = if endCard
				then 720 + 46 * (1 - settle) - 8 * hold
				else 480 - 25 * unit * (1 - pull) + 58 * push + 136 * widen + 36 * recoil
			local cy = if endCard then 270 else 270 + 252 * unit - 95 * pull + 104 * push
			put(throne, cx, cy, side, side)
			throne.ImageColor3 = if reveal
				then rgb(52, 42, 76):Lerp(white, ignition):Lerp(rgb(255, 224, 175), power * 0.55)
				else white
			local ex, ey = cx + 25 * unit, cy - 252 * unit
			local beam = (1 - pull) ^ 2 * ignition + 0.14 * power
			local glintSize = beam * (155 + 155 * kick(beat.eye, 0.27))
			put(eye, ex, ey, glintSize, glintSize)
			eye.Rotation = t * 40
			put(shine, ex, ey, beam * 1280, beam * 6)
			local twinkle = unit * (175 + 80 * math.sin(7 * t))
			put(glimmer, cx + 10 * unit, cy - 525 * unit, twinkle, twinkle)
			glimmer.Rotation = t * 35
			put(aura, cx, cy - side * 0.16, side * 1.8, side * 1.8)
			aura.ImageTransparency = 0.75 - 0.25 * push
			originX, originY = cx - 204 * unit, cy - 347 * unit
			if charging then
				local energy = out(ramp(t, beat.charge, 1.55))
				local pulse = math.sin((t - beat.charge) * 13)
				local compress = smooth(ramp(t, beat.release - 0.43, 0.4))
				local travel = ramp(t, beat.release, beat.flight - beat.release) ^ 1.72
				-- The star stays fixed in the throne artwork's coordinates until release.
				-- Its wake always ends at the palm, even as the lens recoils.
				local reach = travel * (width * 0.62 + 245)
				local angle = math.rad(5)
				x, y = originX - reach * math.cos(angle), originY - reach * math.sin(angle)
				d = (86 + 6 * pulse + 57 * gather - 81 * compress) * energy + 144 * recoil
				-- Keep the foreground ring clear of the visor as the camera widens.
				local diameter = (side * 0.245 * (1 - 0.46 * compress) + 465 * recoil) * energy
				put(halo, originX, originY, diameter, diameter)
				halo.Rotation = 22 * t + 93 * gather + 120 * widen
				halo.ImageTransparency = 0.36 + 0.64 * recoil
				for _, ray in { trail, filament } do
					ray.Rotation = math.deg(angle)
					put(ray, (x + originX) / 2, (y + originY) / 2, reach, (if ray == trail then 56 else 14) * recoil)
				end
			end
		end
		if impact then
			x, y = 480, 370
		end
		moving(t, if endCard then 270 elseif reveal then originX else x, if reveal then originY else y)
		core.Visible = charging
		core.Rotation = if charging then 45 * widen + 90 * recoil else 0
		put(core, x, y, d, d)
		flareUp.Visible = core.Visible
		local glow = d * (2.5 + 0.19 * math.sin(15 * t))
		put(flareUp, x, y, glow, glow)
		flareUp.Rotation = t * 57
		for i, bolt in bolts do
			bolt.Visible = charging and t >= beat.surge and not firing and math.floor(t * 13) % 2 == i - 1
			bolt.Rotation = math.floor(t * 7) * 67
			put(bolt, x, y, d * 1.65, d * 0.66)
		end
		ring.Visible = (impact and t >= beat.slam) or firing
		local wave = out(if impact then ramp(t, beat.slam, 0.54) else ramp(t, beat.release, 0.28))
		local radius = 87 + wave * (if impact then 1100 else 530)
		put(ring, if firing then originX else x, if firing then originY else y, radius, radius)
		ring.Rotation = t * 60
		ring.ImageTransparency = wave
		nova.Visible = impact and t >= beat.slam
		local starSize = (if flashes then 580 else 285) * kick(beat.slam, 0.52)
		put(nova, x, y, starSize, starSize)

		mask.Visible = endCard
		drawTitle(t)
		if endCard then
			put(mask, 630 - width / 2, 270, width, 540)
		end
		local blast = if endCard
			then 0
			elseif impact then 0.54 * kick(beat.slam, 0.21)
			else 0.3 * kick(beat.release, 0.19)
		flash.BackgroundColor3 = if flashes then rgb(255, 237, 182) else ink
		flash.BackgroundTransparency = 1 - blast
		put(flash, 480, 270, width, 590)
		local bars = if reveal then 40 + 85 * (1 - pull) else 40
		put(top, 480, bars - 390, width, 780)
		put(bottom, 480, 540 - bars + 390, width, 780)
		stage.Visible = t < beat.black
		-- Cut the rumble to black, then let the court emerge before the lettering.
		if t >= beat.black then
			fade.BackgroundTransparency = ramp(t, beat.black, Film.duration - beat.black)
		elseif endCard then
			fade.BackgroundTransparency =
				math.min(out(ramp(t, beat.title, 0.76)), 1 - smooth(ramp(t, beat.fade, beat.black - beat.fade)))
		elseif impact then
			fade.BackgroundTransparency = 1 - smooth(ramp(t, beat.title - 0.36, 0.3))
		else
			fade.BackgroundTransparency =
				math.min(ramp(t, 0, 0.28), 1 - ramp(t, beat.court - 0.11, 0.11) + ramp(t, beat.court, 0.16))
		end
	end
end

return Film
