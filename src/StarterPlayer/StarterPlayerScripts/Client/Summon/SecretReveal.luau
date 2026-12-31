--!strict
-- Secret and Divine recruits, and a Limited hero coming in. Positions and time use the reference clip's 576 x 322, 30 fps
-- coordinates. Sample at render time so the flight and flash stay in sync at any frame rate.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local CometTrail = require(script.Parent.CometTrail)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

local SecretReveal = {}
local V = Vector2.new
local rgb = Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local CENTER = V(288, 161)
local GLOW = "rbxasset://textures/particles/sparkles_main.dds"
local HAZE = "rbxasset://textures/particles/smoke_main.dds"
local BLOOM = "rbxasset://textures/glow.png"
local CYAN = rgb(105, 239, 255)
local GOLD = rgb(255, 201, 57)
local VIOLET = rgb(153, 101, 255)

-- Warm the built-in lights when the recruit UI loads. BattleView preloads the hero cards.
task.spawn(function()
	local labels = {}
	for _, asset in { GLOW, HAZE, BLOOM, UiIcons.Pets.CrackBurst, UiIcons.Pets.LightPillar, UiIcons.Pets.Sunburst } do
		local label = Instance.new("ImageLabel")
		label.Image = asset
		table.insert(labels, label)
	end
	ContentProvider:PreloadAsync(labels)
	for _, label in labels do
		label:Destroy()
	end
end)

-- Each key describes the whole curved trail in camera space, from the tail to the moving star.
-- Moving the control points as well as the tip gives the turns their sweeping parallax.
local function key(
	frame: number,
	x: number,
	y: number,
	ax: number,
	ay: number,
	bx: number,
	by: number,
	hx: number,
	hy: number
)
	return { frame = frame, tail = V(x, y), a = V(ax, ay), b = V(bx, by), head = V(hx, hy) }
end
local keys = {
	key(16, 372, 118, 372, 118, 372, 118, 372, 118),
	key(19, 464, 57, 435, 74, 390, 102, 357, 121),
	key(23, 620, -20, 524, 30, 388, 108, 284, 163),
	key(30, 639, -45, 490, 37, 305, 145, 202, 205),
	key(34, 628, -25, 490, 50, 307, 144, 172, 220),
	key(37, 623, 12, 340, 135, 68, 302, 169, 231),
	key(40, 638, 188, 198, 350, -15, 385, 225, 153),
	key(43, -30, 348, 84, 234, 151, 122, 282, 106),
	key(47, -38, 330, 100, 191, 176, 91, 337, 101),
	key(51, -48, 275, 124, 130, 248, 71, 390, 108),
	key(54, -32, 90, 160, 16, 341, 22, 380, 91),
	key(56, -34, 22, 246, 9, 414, 33, 394, 158),
	key(59, 254, -57, 454, -33, 401, 148, 379, 200),
	key(62, 457, -44, 443, 82, 387, 232, 341, 227),
	key(65, 569, -47, 489, 156, 394, 281, 306, 222),
	key(70, 650, 125, 502, 343, 379, 275, 234, 161),
	key(73, 595, 372, 448, 349, 277, 222, 215, 136),
	key(76, 434, 389, 341, 307, 218, 176, 196, 92),
	key(79, 337, 396, 223, 276, 164, 59, 202, 79),
	key(82, 259, 371, 9, 219, 80, -7, 242, 109),
	key(85, 125, 371, -83, 44, 25, -118, 288, 144),
	key(88, -24, -32, 54, -10, 209, 124, 333, 176),
	key(92, -46, -38, 173, 92, 293, 211, 399, 193),
	key(96, -58, 47, 144, 149, 286, 218, 426, 191),
	key(99, -32, 168, 274, 297, 503, 239, 395, 145),
	key(101, -32, 222, 308, 368, 538, 240, 360, 121),
	key(104, 650, 357, 489, 302, 463, 92, 332, 119),
	key(107, 639, 143, 528, 92, 393, 32, 258, 169),
	key(111, 630, 36, 485, -10, 359, 110, 214, 192),
	key(115, 641, -20, 475, 35, 348, 131, 264, 174),
	key(119, 654, -67, 458, 29, 184, 205, 124, 238),
	key(122, 630, -42, 396, 75, 58, 323, 83, 267),
	key(125, 664, 92, 486, 272, -85, 370, 175, 222),
	key(128, -42, 374, 28, 309, 172, 219, 266, 173),
	key(130, -70, 395, 35, 321, 180, 218, 288, 161),
}
local hits = {
	{ frame = 16, pos = V(372, 118), color = rgb(177, 211, 255) },
	{ frame = 34, pos = V(172, 220), color = rgb(60, 73, 255) },
	{ frame = 51, pos = V(390, 108), color = rgb(255, 15, 62) },
	{ frame = 70, pos = V(234, 161), color = rgb(0, 255, 164) },
	{ frame = 88, pos = V(333, 176), color = rgb(255, 143, 16) },
	{ frame = 101, pos = V(360, 121), color = rgb(255, 40, 189) },
	{ frame = 115, pos = V(264, 174), color = rgb(255, 217, 0) },
	{ frame = 130, pos = CENTER, color = CYAN },
}

local function ramp(t: number, start: number, stop: number): number
	return math.clamp((t - start) / (stop - start), 0, 1)
end

local function scale(p: Vector2): UDim2
	return UDim2.fromScale(p.X / 576, p.Y / 322)
end

local function frame(parent: Instance, name: string, z: number, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundTransparency = if color then 0 else 1
	f.BackgroundColor3 = color or WHITE
	f.AnchorPoint = V(0.5, 0.5)
	f.Position = scale(CENTER)
	f.Size = scale(CENTER * 2)
	f.ZIndex = z
	f.Parent = parent
	return f
end

local function light(parent: Instance, asset: string, z: number, color: Color3): ImageLabel
	local img = Instance.new("ImageLabel")
	img.Name = "Light"
	img.BackgroundTransparency = 1
	img.Image = asset
	img.ImageColor3 = color
	img.AnchorPoint = V(0.5, 0.5)
	img.Position = scale(CENTER)
	img.Size = scale(V(1, 1))
	img.ZIndex = z
	img.Parent = parent
	return img
end

local function gradient(f: Frame, across: boolean)
	local g = Instance.new("UIGradient")
	g.Rotation = if across then 90 else 0
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, if across then 1 else 0.1),
	})
	g.Parent = f
end

-- A soft core made from UI alone for the first pull while the glow texture streams in.
local function fallbackGlow(parent: Frame, z: number)
	local discs = {}
	for i = 1, 7 do
		local disc = frame(parent, "Glow", z, WHITE)
		disc.BackgroundTransparency = 1 - 0.46 / i
		disc.Visible = false
		disc.Size = UDim2.new()
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = disc
		table.insert(discs, disc)
	end
	return function(pos: Vector2, radius: number, color: Color3)
		for i, disc in discs do
			local diameter = radius * 2 * (i / #discs) ^ 1.5
			disc.Position = scale(pos)
			disc.Size = scale(V(diameter, diameter))
			disc.BackgroundColor3 = color
			disc.Visible = radius > 1
		end
	end
end

local function sprite(parent: Instance, image: string, z: number, color: Color3)
	local img = light(parent, image, z, color)
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	return img
end

local function star(parent: Instance, z: number, flying: boolean?)
	local root = frame(parent, "Star", z)
	root.Size = UDim2.new()
	root.Visible = false
	local aura = light(root, GLOW, 1, WHITE)
	aura.Size = UDim2.fromScale(2.4, 2.4)
	local spikes = sprite(root, UiIcons.Pets.CrackBurst, 2, WHITE)
	spikes.Size = UDim2.fromScale(1.15, 1.15)
	local core = sprite(root, UiIcons.Pets.CrackBurst, 3, WHITE)
	core.Size = UDim2.fromScale(0.91, 0.91)
	-- The hot center stays bright even while the atlas is loading.
	local pixel = frame(root, "Core", 4, WHITE)
	pixel.Size = UDim2.fromScale(0.13, 0.13)
	if flying then
		-- Stepped white glints also carry the silhouette while textures stream in.
		for _, x in { -1, 1 } do
			for _, y in { -1, 1 } do
				for i = 1, 6 do
					local glint = frame(root, "Glint", 4, WHITE)
					local radius = i * 0.053
					local width = if i < 3 then 0.092 else 0.051
					glint.Position = UDim2.fromScale(0.5 + x * radius, 0.5 + y * radius)
					glint.Size = UDim2.fromScale(width, width)
					glint.BackgroundTransparency = (i / 7) ^ 2
				end
			end
		end
	end
	return function(pos: Vector2, size: number, color: Color3, angle: number)
		if size > 1 then
			root.Position = scale(pos)
			root.Size = scale(V(size, size))
			core.Rotation = angle
			spikes.Rotation = angle
			spikes.ImageColor3 = color
			aura.ImageColor3 = color
		end
		root.Visible = size > 1
	end
end

local function ring(parent: Instance, z: number)
	local circle = frame(parent, "Ripple", z)
	circle.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = circle
	local edge = Instance.new("UIStroke")
	edge.Parent = circle
	return function(pos: Vector2, diameter: number, color: Color3, opacity: number)
		circle.Visible = opacity > 0
		circle.Position = scale(pos)
		circle.Size = scale(V(diameter, diameter))
		edge.Color = color
		edge.Transparency = 1 - opacity
	end
end

-- Bank through the corners and push past each star on contact. All depths share
-- one camera, with less translation on the distant sky than on the comet.
local function camera(t: number)
	local release = 1 - ramp(t, 119, 130)
	local motion = ramp(t, 10, 26) * release
	local pulse, shake = 0, 0
	for _, hit in hits do
		local age = t - hit.frame
		pulse += math.exp(-0.16 * (age - 1) ^ 2)
		if age >= 0 then
			shake += math.exp(-0.47 * age) * math.sin(age * 3.1)
		end
	end
	local roll = motion * (0.37 * math.sin(t * 0.172 - 2.1) + 0.115 * math.sin(t * 0.39))
	local zoom = 1 + motion * (0.13 + 0.19 * math.cos(t * 0.22)) + 0.32 * pulse * release
	local pan = V(27 * math.sin(t * 0.24), 12 * math.cos(t * 0.36)) * motion + V(12, -6) * shake
	local cos, sin = math.cos(roll), math.sin(roll)
	local function project(p: Vector2)
		local d = p - CENTER
		return CENTER + V(cos * d.X - sin * d.Y, sin * d.X + cos * d.Y) * zoom + pan
	end
	return project, zoom, roll, pan
end

-- Sweep around the edge during reverse turns. A straight interpolation from one
-- side to the other would cross the camera and flip the tail in a single frame.
local function sweep(a: Vector2, b: Vector2, u: number): Vector2
	local start, finish = a - CENTER, b - CENTER
	local angle = math.atan2(start.Y, start.X)
	local arc = (math.atan2(finish.Y, finish.X) - angle + math.pi) % (2 * math.pi) - math.pi
	local theta = angle + u * arc
	return CENTER + V(math.cos(theta), math.sin(theta)) * (start.Magnitude * (1 - u) + finish.Magnitude * u)
end

local function flight(parent: Frame, reveal: Frame)
	local drawTrail = CometTrail.create(parent)
	local source = star(parent, 5, true)
	local tailLights = {}
	for i = 1, 24 do
		local glow = light(parent, GLOW, 2, WHITE)
		glow.ImageTransparency = 0.63
		tailLights[i] = glow
	end
	local sparks = {}
	for i = 1, 29 do
		local mote = frame(parent, "Cinder", 5, WHITE)
		mote.Size = UDim2.new()
		sparks[i] = mote
	end
	local head = star(parent, 5, true)
	local target = star(parent, 2)
	local ripple = ring(parent, 2)
	local haze = light(parent, HAZE, 1, WHITE)
	local flare = light(parent, GLOW, 2, WHITE)
	local impact = light(parent, GLOW, 2, WHITE)
	local headGlow = fallbackGlow(parent, 2)
	local hitGlow = fallbackGlow(parent, 1)
	local glint = frame(parent, "Flare", 2, WHITE)
	local taper = Instance.new("UIGradient")
	taper.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	taper.Parent = glint
	local warming = true
	local n = 1
	local hit = 0
	return function(t: number, project: (Vector2) -> Vector2, zoom: number)
		while n < #keys - 1 and t > keys[n + 1].frame do
			n += 1
		end
		local a, b = keys[n], keys[n + 1]
		local u = ramp(t, a.frame, b.frame)
		local p0, p1 = project(sweep(a.tail, b.tail, u)), project(a.a:Lerp(b.a, u))
		local p2, p3 = project(a.b:Lerp(b.b, u)), project(a.head:Lerp(b.head, u))
		while hit < #hits and t >= hits[hit + 1].frame do
			hit += 1
			if hit < #hits and t - hits[hit].frame < 5 then
				SoundPlayer.playStar(hit, false, reveal)
				SoundPlayer.play(
					if hit < 4 then "summon_charge_rare" else "summon_charge_epic",
					{ pitch = 0.82 + hit * 0.07, volume = 0.65, reveal = reveal }
				)
			end
		end
		local nextHit = hits[math.min(hit + 1, #hits)]
		local current = hits[math.max(hit, 1)]
		local color = current.color
		local lead = ramp(t, nextHit.frame - 11, nextHit.frame)
		local age = t - current.frame
		local flash = math.max(lead ^ 5, if age >= 0 then 1 - ramp(age, 0, 6) else 0)
		local pos = project(if age >= 0 and age < 6 then current.pos else nextHit.pos)
		local tint = if age >= 0 and age < 6 then color else nextHit.color
		haze.Position = scale(pos)
		haze.Size = scale(V(505, 337) * (0.34 + flash))
		haze.ImageColor3 = tint
		haze.ImageTransparency = 1 - flash
		flare.Position = scale(pos)
		flare.Size = scale(V(395, 9) * (lead + flash))
		flare.ImageColor3 = tint:Lerp(WHITE, 0.25)
		impact.Position = scale(pos)
		impact.Size = scale(V(177, 154) * flash)
		impact.ImageColor3 = tint
		glint.Position = scale(pos)
		glint.Size = scale(V(310 * (lead + flash), 1 + 2 * flash))
		glint.BackgroundColor3 = tint
		glint.BackgroundTransparency = 1 - math.max(lead * 0.44, flash * 0.9)
		local power = ramp(t, 16, 20)
		if warming then
			warming = not flare.IsLoaded
			headGlow(p3, if warming then power * 49 else 0, color)
			hitGlow(pos, if warming then 147 * flash else 0, tint)
		end
		target(project(nextHit.pos), lead * (17 + flash * 38), nextHit.color, 45)
		ripple(
			project(current.pos),
			(8 + math.max(0, age) * 17) * zoom,
			color:Lerp(WHITE, 0.4),
			if age >= 0 then 1 - ramp(age, 0, 8) else 0
		)
		local size = (48 + 21 * math.sin(t * 0.29) ^ 2 + flash * 18) * ramp(t, 14, 17) * zoom
		head(p3, size, color, 45 + 12 * math.sin(t * 0.48))
		if t < 16 then
			return
		end
		-- The launch flare anchors the near end until it passes the camera.
		-- The final turn drives into the central flash, with the trail still intact.
		local launch = ramp(t, 16, 23)
		local origin = drawTrail(p0, p1, p2, p3, launch, zoom ^ 0.65, color)
		source(origin, (44 + launch * 94) * (1 - ramp(t, 23, 26)), color, 45)
		local function sample(s: number)
			local r = 1 - s
			return origin * r ^ 3 + p1 * (3 * s * r * r) + p2 * (3 * s * s * r) + p3 * s ^ 3
		end
		for i, glow in tailLights do
			local s = (i - 0.5) / #tailLights
			local diameter = (100 - 60 * s) * power
			glow.Position = scale(sample(s))
			glow.Size = scale(V(diameter, diameter))
			glow.ImageColor3 = color
		end
		-- Flecks shed sideways from the curved trail, not from a fixed point on the screen.
		for i, mote in sparks do
			local f = (i * 0.618 + t * 0.048) % 1
			local p = sample(1 - f * 0.8)
			local drift = V(math.cos(i * 13.8), math.sin(i * 13.8)) * f * (26 + 6 * (i % 7))
			mote.Position = scale(p + drift)
			mote.Size = scale(V(if i % 4 == 0 then 4 else 2, 2))
			mote.BackgroundColor3 = color:Lerp(WHITE, if i % 3 == 0 then 0.87 else 0.26)
			mote.BackgroundTransparency = 1 - (1 - f) * power
		end
	end
end

-- Depth streaks accelerate into the impact. The broad rays open behind the silhouette
-- and recede to a slow star field while the player reads the result.
local function sky(parent: Frame, divine: boolean)
	local random = Random.new(493)
	local palette = if divine
		then { GOLD, WHITE, CYAN, rgb(255, 154, 60) }
		else { CYAN, rgb(41, 114, 255), rgb(255, 115, 239), VIOLET }
	local navy = frame(parent, "Night", 1, rgb(4, 10, 38))
	navy.Size = UDim2.fromScale(3, 3)
	local fog = light(parent, HAZE, 2, if divine then rgb(120, 113, 255) else rgb(67, 82, 255))
	fog.Size = scale(V(910, 560))
	local rays = {}
	local dust = {}
	for i = 1, 84 do
		local angle = i * math.pi * 2 / 84 + random:NextNumber(-0.027, 0.027)
		local dir = V(math.cos(angle), math.sin(angle))
		local ray = sprite(parent, UiIcons.Pets.LightPillar, 3, palette[1 + i % #palette])
		ray.ImageTransparency = 1
		ray.Rotation = math.deg(angle) - 90
		local length = random:NextNumber(222, 590)
		local width = random:NextNumber(8, 24)
		ray.Size = scale(V(width, length))
		table.insert(rays, { bar = ray, dir = dir, length = length, delay = random:NextNumber(0, 3) })
		local streak = frame(parent, "Streak", 4, palette[1 + i % #palette]:Lerp(WHITE, 0.5))
		streak.Rotation = math.deg(angle)
		gradient(streak, false)
		table.insert(
			dust,
			{ bar = streak, dir = dir, phase = random:NextNumber(), speed = random:NextNumber(0.65, 1.5) }
		)
	end
	local burst = sprite(parent, UiIcons.Pets.Sunburst, 5, WHITE)
	local burstEdge = sprite(parent, UiIcons.Pets.Sunburst, 4, if divine then GOLD else CYAN)
	local galaxy = sprite(parent, UiIcons.SummonGalaxy, 3, WHITE)
	local bloom = light(parent, BLOOM, 2, WHITE)
	local aura = light(parent, GLOW, 6, if divine then GOLD else VIOLET)
	local core = light(parent, GLOW, 7, WHITE)
	local wave = ring(parent, 8)
	local orbit = ring(parent, 8)
	local twinkles = {}
	for _ = 1, 15 do
		table.insert(twinkles, star(parent, 9))
	end
	return function(t: number, zoom: number, roll: number, pan: Vector2)
		local reveal = ramp(t, 128, 136)
		local settle = ramp(t, 139, 150)
		local pulse = math.sin(t * 0.12)
		navy.BackgroundTransparency = 1 - reveal
		fog.ImageTransparency = 1 - reveal
		fog.Rotation = t * 0.18
		local speed = ramp(t, 0, 85) * (1 - ramp(t, 116, 129)) + ramp(t, 131, 144) * (1 - 0.44 * settle)
		local distance = if t < 130 then t * t / 2500 else 130 ^ 2 / 2500 + (t - 130) * 0.024
		local axis = CENTER + pan * 0.68 + V(33 * math.sin(0.152 * t), 19 * math.cos(0.16 * t)) * (1 - reveal)
		local cos, sin = math.cos(roll), math.sin(roll)
		for i, particle in dust do
			local p = (distance * particle.speed + particle.phase) % 1
			local dir = particle.dir
			local turn = V(cos * dir.X - sin * dir.Y, sin * dir.X + cos * dir.Y)
			local d = (22 + 447 * p * p) * (1 + (zoom - 1) * p)
			local size = 1.8 + speed * p * p * 125
			particle.bar.Position = scale(axis + turn * d + pan * p * 0.56)
			particle.bar.Rotation = math.deg(math.atan2(turn.Y, turn.X))
			particle.bar.Size = scale(V(size, if i % 5 == 0 then 1.9 else 1.1))
			particle.bar.BackgroundTransparency = 1 - (0.43 + 0.57 * speed) * math.sin(p * math.pi) * ramp(t, 3, 33)
		end
		if t < 124 then
			return
		end
		for i, ray in rays do
			local p = ramp(t, 128 + ray.delay, 134 + ray.delay)
			local fade = ramp(t, 138 + ray.delay, 149 + ray.delay)
			ray.bar.Position = scale(CENTER + ray.dir * (ray.length * (p - 0.5) + fade * 65))
			ray.bar.ImageTransparency = 1 - p * (1 - 0.94 * fade) * (0.86 + 0.14 * math.sin(i + t * 0.42))
		end
		local lightUp = ramp(t, 124, 133)
		local spread = ramp(t, 130, 137)
		local diameter = (68 + 636 * spread) * (1 - 0.44 * settle)
		burstEdge.Size = scale(V(diameter, diameter))
		burstEdge.Rotation = t * 1.25
		burst.Size = scale(V(diameter, diameter) * 0.86)
		burst.Rotation = 17 - t * 0.8
		burst.ImageTransparency = 1 - spread * (1 - 0.97 * settle)
		burstEdge.ImageTransparency = 1 - spread * (1 - 0.89 * settle)
		galaxy.Size = scale(V(695, 553) * lightUp)
		galaxy.ImageTransparency = 1 - settle * 0.21
		galaxy.Rotation = 12 + 5 * math.sin(t * 0.05)
		bloom.Size = scale(V(860, 860) * lightUp)
		bloom.ImageColor3 = if divine then GOLD else CYAN
		bloom.ImageTransparency = 1 - lightUp * (1 - 0.82 * settle)
		bloom.Rotation = t * 0.45
		aura.Size = scale(V(513, 450) * lightUp * (1 + 0.04 * pulse))
		core.Size = scale(V(395, 367) * lightUp * (1 - 0.34 * settle))
		local age = (t - 131) % 39
		wave(CENTER, 72 + age * 10, if divine then GOLD else CYAN, 0.9 * (1 - age / 39) * reveal)
		orbit(CENTER, 231 + 8 * pulse, if divine then GOLD else rgb(158, 170, 255), settle * (0.47 + 0.16 * pulse))
		for i, draw in twinkles do
			local angle = i * 2.4 + t * 0.004
			local radius = 111 + math.sin(i * 12.3) * 18
			local pos = CENTER + V(math.cos(angle) * radius * 1.35, math.sin(angle) * radius * 0.94)
			local size = (7 + 25 * math.sin(t * 0.12 + i * 11.74) ^ 6) * settle
			draw(pos, size, palette[1 + i % #palette], i * 32 + t * 0.26)
		end
	end
end

function SecretReveal.create(parent: Frame, heroId: string): (number) -> boolean
	local def = HeroDefinitions[heroId]
	local divine = def.rarity == "Divine"
	local skyLayer = frame(parent, "Starfield", 1, rgb(0, 0, 0))
	local black = frame(skyLayer, "Blackout", 0, rgb(0, 0, 0))
	black.Size = UDim2.fromScale(3, 3)
	local drawSky = sky(skyLayer, divine)
	local flightLayer = frame(parent, "Comet", 2)
	local drawFlight = flight(flightLayer, parent)
	local impact = sprite(parent, UiIcons.Pets.Sunburst, 2, WHITE)
	local whiteout = frame(parent, "Impact", 2, WHITE)
	whiteout.Size = UDim2.fromScale(3, 3)
	-- Keep the sprite behind the opaque sky during flight. An invisible ImageLabel
	-- can defer loading its texture until after the silhouette has already passed.
	local hero = MenuKit.portrait("HeroArt", scale(CENTER), scale(V(253, 253)), parent, false)
	hero.AnchorPoint = V(0.5, 0.5)
	hero.ZIndex = 0
	MenuKit.showArt(hero, heroId, true, true)

	local function label(name: string, text: string, y: number, height: number, color: Color3)
		local made = SuperheroTheme.text(
			name,
			text,
			color,
			scale(V(288, y)),
			scale(V(443, height)),
			parent,
			{ strokeThickness = 2, zIndex = 4 }
		)
		made.AnchorPoint = V(0.5, 0.5)
		return made
	end
	-- "SECRET" as "S E C R E T".
	local word = string.gsub(string.upper(def.look), "(.)", "%1 ")
	local accent = if divine
		then rgb(255, 226, 145)
		elseif def.look == "Limited" then rgb(255, 255, 255)
		else rgb(192, 217, 255)
	local rarity = label("Rarity", `• {word}•`, 36, 16, accent)
	if def.look == "Limited" then
		Rainbow.paint(rarity)
	end
	local name = label("HeroName", string.upper(def.name), 251, 21, WHITE)
	local outcome = label("Outcome", "BAG > HEROES", 277, 11, accent)
	local previous = -1
	local loadDelay = 0
	return function(seconds: number)
		-- On a cold client hold the charged star until the silhouette can be
		-- drawn. Cap the wait so a failed texture never traps the player.
		if not hero.IsLoaded and previous < 131 then
			loadDelay = math.clamp(seconds - 130 / 30, 0, 3)
		end
		local t = (seconds - loadDelay) * 30
		local project, zoom, roll, pan = camera(t)
		local charging = not hero.IsLoaded and loadDelay > 0 and loadDelay < 3
		drawSky(if charging then t - math.sin(loadDelay * 4) ^ 2 * 1.8 else t, zoom, roll, pan)
		flightLayer.Visible = t < 133
		if flightLayer.Visible then
			drawFlight(t, project, zoom)
		end
		local punch = ramp(t, 129, 133) * (1 - ramp(t, 133, 137))
		local blastSize = 1400 * ramp(t, 129, 135) ^ 2
		impact.Size = scale(V(blastSize, blastSize))
		impact.ImageTransparency = 1 - punch
		whiteout.BackgroundTransparency = 1 - punch ^ 3
		if previous < 124 and t >= 124 then
			SoundPlayer.play("summon_charge_big", { reveal = parent })
		end
		if previous < 132 and t >= 132 then
			SoundPlayer.playSummonBurst(def.rarity, parent)
		end
		if previous < 150 and t >= 150 then
			SoundPlayer.play("reveal_outcome_new", { reveal = parent })
		end
		previous = t
		if t >= 133 then
			hero.ZIndex = 3
			local settle = 1 - (1 - ramp(t, 134, 148)) ^ 2
			local size = 331 - 162 * settle
			hero.Size = scale(V(size, size))
			hero.Position = scale(V(288 + pan.X, 161 - 10 * settle + math.sin(t * 0.091) * 2 + pan.Y))
			hero.ImageColor3 = Color3.new(0, 0, 0):Lerp(WHITE, ramp(t, 141, 148))
		end
		rarity.Visible = t >= 148
		name.Visible = t >= 149
		outcome.Visible = t >= 153
		rarity.Position = scale(V(288, 36 - 7 * (1 - ramp(t, 148, 153))))
		name.Position = scale(V(288, 251 + 9 * (1 - ramp(t, 149, 154))))
		return t >= 165
	end
end

return SecretReveal
