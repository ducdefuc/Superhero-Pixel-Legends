--!strict
-- Original idle sprite plus the cutscene's hand-animated casting arm.
-- Keep the hood and mask together on a single, unchanging patch of the sheet.
local Cels = {}
local boss = require(game:GetService("ReplicatedStorage").Features.Sprites.SpriteSheets).enemies.EmperorGodBoss
Cels.image = boss.images[1]
local rgb = Color3.fromRGB
local palette: { [string]: Color3 } = {
	k = rgb(9, 7, 18),
	v = rgb(31, 26, 47),
	b = rgb(54, 48, 76),
	s = rgb(88, 83, 115),
	m = rgb(139, 139, 164),
	l = rgb(195, 199, 219),
	w = rgb(249, 249, 255),
	o = rgb(225, 137, 26),
	g = rgb(255, 213, 74),
	f = rgb(255, 254, 178),
}
local colors: { Color3 } = {}
local ids: { [string]: number } = {}
for letter, c in palette do
	table.insert(colors, c)
	ids[letter] = #colors
end

-- Four distinct foreshortened gauntlet drawings. Coordinates are relative
-- to the palm, which also anchors the charge and the release.
local fists = {
	{
		"...kkkkkk",
		".kkllwwllkk",
		"klwksllklmsk",
		"klmkbmmkmsbk",
		"kmskkkkkkbbk",
		".kkmlwwllmsk",
		"..ksmlmmmssk",
		"...kkbsssskk",
		".....kkkkk",
	},
	{
		"......kk",
		".....klmk",
		".kk..klwkk",
		"klmkkklmsk",
		"klskmskmkbk",
		".kkllskssbk",
		".kmlmkkbsmkk",
		"..kskmlmlmsk",
		"...kksmmssk",
		".....kkkkk",
	},
	{
		".........kk",
		".kk.....klwk",
		"klmk....klmk",
		".ksmkk..kllk",
		"kkksmlkkklsk",
		"klmkkmlmklsk",
		".kslmkkmsmmk",
		"..kkmlslmmsk",
		"....ksmmmsbk",
		".....kkssbk",
		".......kkk",
	},
	{
		"....kk",
		"...klmk",
		"kk..klmk.kk",
		"klkk.kskklmk",
		".ksmkkmsklsk",
		"kkksmklmkmsk",
		"klmkkmllmmsk",
		".kkmlmllmmmk",
		"kkksmlmmmsbk",
		"klmkksmssbk",
		".kksmssbbk",
		"...kkkkkk",
	},
}
local W, H = 68, 64
local function artist()
	local pixels = buffer.create(W * H)
	local function strip(x: number, y: number, n: number, c: string)
		x = math.round(x) + 64
		y = math.round(y) + 10
		n = math.round(n)
		if y < 0 or y >= H or x >= W or x + n <= 0 or n <= 0 then
			return
		end
		local a = math.max(0, x)
		buffer.fill(pixels, y * W + a, ids[c], math.min(W, x + n) - a)
	end
	local function stamp(sheet: { string }, x: number, y: number)
		for row, line in sheet do
			for j = 1, #line do
				local c = string.sub(line, j, j)
				if c ~= "." then
					strip(x + j - 1, y + row - 1, 1, c)
				end
			end
		end
	end
	local function disc(x: number, y: number, r: number, c: string)
		for dy = -r, r do
			local dx = math.floor(math.sqrt((r + 0.32) ^ 2 - dy * dy))
			strip(x - dx, y + dy, dx * 2 + 1, c)
		end
	end
	local function line(x: number, y: number, u: number, v: number, r: number, c: string)
		local steps = math.max(1, math.ceil(math.max(math.abs(x - u), math.abs(y - v))))
		for i = 0, steps do
			disc(x + (u - x) * i / steps, y + (v - y) * i / steps, r, c)
		end
	end
	local function plate(x: number, y: number, u: number, v: number, r: number)
		line(x, y, u, v, r, "k")
		line(x, y, u, v, r - 1, "b")
		line(x, y - 1, u, v - 1, r - 2, "m")
		line(x - 1, y - 2, u - 1, v - 2, r - 3, "l")
		disc(u - 1, v - 2, 1, "w")
	end
	local function arm(x: number, y: number, ex: number, ey: number, px: number, py: number)
		line(x, y, ex, ey, 4, "k")
		line(x, y, ex, ey, 3, "v")
		line(x - 1, y - 1, ex - 1, ey - 1, 1, "s")
		disc(ex, ey, 4, "k")
		disc(ex, ey, 3, "s")
		plate(ex + (px - ex) * 0.22, ey + (py - ey) * 0.22, ex + (px - ex) * 0.8, ey + (py - ey) * 0.8, 4)
		disc(px, py, 4, "k")
	end
	local function draw(t: number, k: { number })
		buffer.fill(pixels, 0, 0)
		local px, py = k[4], k[5]
		local fist = math.round(k[6])
		arm(-11, 29, k[2], k[3], px, py)
		stamp(fists[fist], px - 6, py - (if fist == 4 then 7 else 5))
		if (t >= 2.37 and t < 3.52) or (t >= 4.7 and t < 6.2) then
			strip(px - 3, py + 1, 2, "g")
			strip(px - 1, py + 2, 3, "o")
			if fist > 1 then
				strip(px + 3, py - 3, 1, "f")
			end
		end
		return pixels
	end
	return draw
end

-- Time, elbow x/y, palm x/y, fingers, cape lift.
local keys = {
	{ 0, -14, 42, -18, 48, 1, 0.08 },
	{ 0.82, -14, 42, -18, 48, 1, 0.16 },
	{ 1.13, -16, 40, -18, 44, 1, 0.42 },
	{ 1.48, -16, 39, -20, 42, 1, 0.51 },
	{ 1.86, -16, 40, -22, 39, 1, 0.32 },
	{ 2.1, -16, 40, -22, 38, 1, 0.28 },
	{ 2.31, -16, 40, -23, 39, 1, 0.38 },
	{ 2.51, -17, 39, -25, 36, 2, 0.4 },
	{ 2.72, -18, 36, -26, 32, 3, 0.45 },
	{ 3.04, -19, 33, -27, 29, 3, 0.52 },
	{ 3.4, -18, 32, -26, 27, 4, 0.65 },
	{ 3.52, -19, 32, -27, 27, 4, 0.5 },
	{ 4.7, -19, 36, -27, 31, 3, 0.28 },
	{ 4.93, -21, 28, -30, 18, 4, 0.54 },
	{ 5.16, -21, 21, -30, 9, 4, 0.85 },
	{ 5.37, -20, 21, -28, 8, 4, 0.74 },
	{ 5.55, -13, 29, -20, 16, 3, 0.51 },
	{ 5.73, -9, 37, -18, 28, 1, 0.28 },
	{ 5.8, -15, 34, -23, 27, 2, 0.32 },
	{ 5.93, -30, 28, -46, 24, 4, 0.72 },
	{ 6.07, -29, 29, -44, 25, 4, 0.89 },
	{ 6.13, -32, 30, -49, 26, 4, 1 },
	{ 6.34, -20, 29, -34, 22, 4, 0.97 },
	{ 6.57, -21, 31, -36, 27, 3, 0.79 },
	{ 6.94, -18, 35, -32, 31, 3, 0.62 },
	{ 7.36, -16, 35, -27, 30, 3, 0.75 },
	{ 9.16, -16, 37, -24, 33, 3, 0.67 },
	{ 9.53, -16, 39, -22, 37, 2, 0.47 },
	{ 9.95, -15, 40, -20, 39, 1, 0.38 },
	{ 10.27, -15, 39, -19, 39, 1, 0.48 },
	{ 10.68, -15, 40, -20, 40, 1, 0.32 },
	{ 11.6, -15, 39, -20, 39, 1, 0.4 },
}
local function sample(t: number)
	local a, b = keys[1], keys[2]
	for i = 2, #keys do
		a, b = keys[i - 1], keys[i]
		if b[1] >= t then
			break
		end
	end
	local p = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
	p = p * p * (3 - 2 * p)
	local result = {}
	for i = 2, #a do
		result[i] = a[i] + (b[i] - a[i]) * p
	end
	return result
end

-- The arm sits behind the original pauldron. Slice only around the old
-- forearm and along the cape's free edge. All coordinates are atlas pixels.
local function original(actor: Frame)
	local root = Instance.new("Frame")
	root.Name = "Original"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(0, 0)
	root.ZIndex = 3
	root.Parent = actor
	local scale = Instance.new("UIScale")
	scale.Scale = 0.25
	scale.Parent = root
	local parts: { ImageLabel } = {}
	local function piece(name: string, x: number, y: number, w: number, h: number)
		local label = Instance.new("ImageLabel")
		label.Name = name
		label.Image = Cels.image
		label.ImageRectOffset = Vector2.new(x, y)
		label.ImageRectSize = Vector2.new(w, h)
		label.ResampleMode = Enum.ResamplerMode.Pixelated
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromOffset(w, h)
		label.Position = UDim2.fromOffset(x - 210, y)
		label.Parent = root
		table.insert(parts, label)
		return label
	end
	piece("Hood", 146, 0, 155, 126)
	local rest = piece("Rest", 100, 125, 72, 62)
	piece("Armor", 171, 125, 130, 62)
	piece("Boots", 110, 186, 191, 94)
	piece("Aura", 300, 0, 60, 144)
	local hem = {}
	for y = 144, 264, 8 do
		table.insert(hem, piece("Hem", 300, y, 60, 8))
	end
	return function(t: number, wind: number, light: number, resting: boolean)
		rest.Visible = resting
		local tint = Color3.new(light, light, light)
		for _, part in parts do
			part.ImageColor3 = tint
		end
		for i, edge in hem do
			local p = i / #hem
			local stretch = p * (15 * wind + 6 * math.sin(5 * t - 4 * p))
			edge.Size = UDim2.fromOffset(60 + math.round(stretch), 8)
		end
	end
end

function Cels.create(actor: Frame)
	local costume = original(actor)
	local draw = artist()
	-- Keep every rectangle assigned to the same pigment. Roblox can present
	-- a position update a frame ahead of its new color in a large ScreenGui.
	-- verify_emperor_intro sweeps the entire sequence against these limits.
	local pools: { [number]: { items: { Frame }, n: number, used: number } } = {}
	local capacities: { [string]: number } =
		{ s = 44, b = 47, v = 35, w = 12, f = 5, g = 8, k = 130, m = 55, l = 42, o = 5 }
	for letter, count in capacities do
		local pool: { Frame } = {}
		for i = 1, count do
			local run = Instance.new("Frame")
			run.Name = "Ink"
			run.BorderSizePixel = 0
			run.Visible = false
			run.BackgroundColor3 = palette[letter]
			run.Parent = actor
			pool[i] = run
		end
		pools[ids[letter]] = { items = pool, used = 0, n = 0 }
	end
	local last = -1
	local oldLight = -1
	local history: { number } = {}
	local widths: { number } = {}
	local indices: { number } = {}
	local bottoms: { number } = {}

	local palm = Vector2.zero
	return function(clock: number)
		local index = math.floor(clock * 15 + 0.5)
		if index == last then
			return palm
		end
		last = index
		local t = index / 15
		local key = sample(t)
		palm = Vector2.new(math.round(key[4]), math.round(key[5]))
		local resting = t < 2.1 or t >= 8.76
		local light = if t < 2.1
			then 0.07 + 0.93 * math.clamp((t - 0.8) * 1.5, 0, 1)
			elseif t < 3.52 then 0.55 + 0.45 * math.clamp((t - 2.37) * 2, 0, 1)
			elseif t >= 6.12 and t < 8.76 then 0.94
			else 1
		costume(t, key[7], light, resting)
		if resting then
			for _, group in pools do
				for i = 1, group.used do
					group.items[i].Visible = false
				end
				group.used = 0
			end
			return palm
		end
		local data = draw(t, key)
		for i, c in colors do
			local group = pools[i]
			group.n = 0
			if light ~= oldLight then
				local shade = Color3.new(c.R * light, c.G * light, c.B * light)
				for _, run in group.items do
					run.BackgroundColor3 = shade
				end
			end
		end
		oldLight = light
		table.clear(history)
		for y = 0, H - 1 do
			local x = 0
			while x < W do
				local offset = y * W + x
				local id = buffer.readu8(data, offset)
				local w = 1
				while x + w < W and buffer.readu8(data, offset + w) == id do
					w += 1
				end
				if id ~= 0 then
					local group = pools[id]
					local pool = group.items
					if history[x] == id and widths[x] == w and bottoms[x] == y then
						local i = indices[x]
						local h = (y - 10) - pool[i].Position.Y.Offset + 1
						pool[i].Size = UDim2.fromOffset(w, h)
					else
						group.n += 1
						local n = group.n
						local run = pool[n]
						run.Position = UDim2.fromOffset(x - 64, y - 10)
						run.Size = UDim2.fromOffset(w, 1)

						if n > group.used then
							run.Visible = true
						end
						history[x], widths[x], indices[x] = id, w, n
					end
					bottoms[x] = y + 1
				end
				x += w
			end
		end
		for _, group in pools do
			for i = group.n + 1, group.used do
				group.items[i].Visible = false
			end
			group.used = group.n
		end
		return palm
	end
end
return Cels
