--!strict
-- Awakening. Portrait changes, light and audio all follow the same heartbeat.
-- Server-confirmed ascensions use violet. A gift's reveal (the loyalty reward and the login calendar's heroes)
-- uses the awarded base card and its rarity's colors: gold for a Legendary, pink for a Mythic.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local Stats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local Art = require(ReplicatedStorage.Features.Sprites.HeroArt)
local Sheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local Icons = require(ReplicatedStorage.Features.UI.UiIcons)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)

local Scene = {}
local V = Vector2.new
local rgb = Color3.fromRGB
local BLACK = rgb(0, 0, 0)
local WHITE = rgb(255, 255, 255)
type Palette = { glow: Color3, light: Color3 }
local ASCENSION = { glow = rgb(137, 55, 255), light = rgb(219, 170, 255) }
local LEGENDARY = { glow = rgb(255, 139, 12), light = rgb(255, 231, 125) }
local MYTHIC = { glow = rgb(255, 92, 176), light = rgb(255, 196, 226) }
local BLOOM = "rbxasset://textures/glow.png"
local GLOW = "rbxasset://textures/particles/sparkles_main.dds"
local HAZE = "rbxasset://textures/particles/smoke_main.dds"
local BLACKOUT = 4
local RETURN = 4.5
local FLASH = 5.04
local READY = 6
local AUTO_CLOSE = READY + 3.5

-- Eye centers in ascended card pixels. One anchor for a visor or profile.
local eyes: { [string]: { Vector2 } } = {
	AberrantCroHero = { V(109, 71) },
	AbomHero = { V(124, 54), V(139, 55) },
	AbsorbingGuyHero = { V(115, 29), V(129, 30) },
	AgentHero = { V(91, 49), V(107, 49) },
	AgentSister = { V(104, 60) },
	Akoya = { V(90, 37), V(106, 38) },
	AldichKianHero = { V(95, 57), V(113, 59) },
	AmericaMaria = { V(101, 53), V(118, 53) },
	AngryHero = { V(114, 41), V(123, 42) },
	AngryWoman = { V(91, 50), V(106, 51) },
	ArkangelHero = { V(141, 115), V(162, 117) },
	ArrowApprentice = { V(87, 70), V(105, 70) },
	ArrowHero = { V(90, 54), V(108, 54) },
	BattleMachine = { V(106, 50), V(121, 52) },
	Barber = { V(122, 65), V(151, 69) },
	BBombHero = { V(125, 58), V(142, 61) },
	Beasto = { V(114, 45), V(129, 46) },
	BeatleFlyer = { V(107, 74), V(133, 75) },
	BladetoothHero = { V(124, 52), V(139, 53) },
	BokpaiHero = { V(97, 62), V(114, 62) },
	BosspinHero = { V(108, 27), V(118, 27) },
	ClawMutant = { V(113, 48), V(131, 48) },
	ColdSoldier = { V(84, 50), V(99, 51) },
	CondorHero = { V(134, 54), V(151, 54) },
	Conqueror = { V(92, 51), V(110, 51) },
	CorveGlavius = { V(105, 48), V(116, 48) },
	CowseyeHero = { V(89, 48), V(111, 48) },
	CrossSkeletonHero = { V(101, 34), V(113, 34) },
	CullObsi = { V(84, 24), V(100, 24) },
	DareDemon = { V(85, 57), V(102, 57) },
	DeathMonger = { V(105, 39), V(120, 40) },
	Deathpool = { V(91, 52), V(115, 53) },
	DeceptiveGod = { V(99, 80), V(113, 81) },
	CantoHero = { V(98, 43), V(112, 43) },
	DrSquidHero = { V(106, 61), V(119, 62) },
	EbonyMao = { V(85, 44), V(101, 44) },
	ElectricHero = { V(97, 70), V(113, 70) },
	Elektri = { V(97, 70), V(116, 71) },
	EmpathyAlien = { V(95, 75), V(116, 76) },
	EnigmaHero = { V(94, 52) },
	ExudosHero = { V(103, 56), V(117, 57) },
	EzzkilStenHero = { V(91, 37), V(113, 37) },
	FireForceHero = { V(100, 53), V(112, 54) },
	FlameHero = { V(100, 64), V(114, 64) },
	GalaxyLord = { V(100, 48), V(120, 49) },
	Gamble = { V(89, 46), V(103, 46) },
	GiantBuster = { V(102, 32), V(111, 32) },
	GravelmanHero = { V(94, 30), V(105, 30) },
	GreenImp = { V(120, 41), V(138, 41) },
	Hellene = { V(98, 88), V(111, 88) },
	InsectMan = { V(81, 41), V(97, 42) },
	InvisibleWarrior = { V(101, 29), V(113, 29) },
	JeanGravy = { V(92, 70), V(107, 71) },
	JobMasterHero = { V(95, 58), V(112, 58) },
	JuggTitan = { V(106, 25), V(119, 25) },
	LaserEye = { V(108, 42) },
	KlavHero = { V(85, 42), V(104, 44) },
	LivingBeamHero = { V(84, 63), V(104, 63) },
	MadRobot = { V(94, 33), V(111, 34) },
	Magika = { V(89, 62), V(104, 62) },
	MetalHero = { V(104, 55), V(118, 55) },
	MetalMongerHero = { V(103, 46), V(114, 48) },
	MetalSurfer = { V(108, 27), V(120, 27) },
	MindProfessor = { V(93, 54) },
	MisterPositiveHero = { V(90, 52), V(109, 52) },
	MoleGuyGagintoHero = { V(88, 44), V(99, 44), V(136, 104) }, -- his goggles, and Gaginto's eye
	MsWonder = { V(95, 66), V(116, 66) },
	MorphiqueHero = { V(96, 63), V(117, 64) },
	Mpaku = { V(101, 32), V(115, 32) },
	NicholasFurios = { V(84, 30) },
	PantherHero = { V(101, 55), V(124, 53) },
	PhantomHero = { V(86, 46) },
	ProximaNight = { V(86, 65), V(100, 65) },
	QuantumLight = { V(90, 67), V(107, 67) },
	RadioactiveGuyHero = { V(97, 73), V(116, 74) },
	RamaTitHero = { V(77, 61), V(99, 62) },
	RedAngryHeroHero = { V(113, 36), V(128, 37) },
	RedCenturiHero = { V(101, 73), V(117, 74) },
	RedDynamoHero = { V(106, 43), V(124, 43) },
	RedProtector = { V(88, 47), V(107, 47) },
	RedSkeleton = { V(81, 43), V(98, 43) },
	Reptile = { V(148, 58) },
	RingHero = { V(87, 49), V(105, 49) },
	RinoHero = { V(112, 55), V(130, 60) },
	RocketVermin = { V(108, 59), V(135, 58) },
	RockHero = { V(105, 47), V(122, 47) },
	Rowg = { V(92, 57), V(110, 58) },
	SentiRobot = { V(97, 47), V(113, 47) },
	ShieldHero = { V(104, 31), V(118, 31) },
	SevenElevenShield = { V(90, 45), V(108, 46) },
	Shukri = { V(111, 55), V(134, 55) },
	SkullRider = { V(97, 55), V(110, 55) },
	SnowTempestHero = { V(100, 58), V(115, 59) },
	SorcererHero = { V(104, 64), V(117, 64) },
	SpeedySilver = { V(108, 60), V(126, 60) },
	SpiderHero = { V(92, 38), V(109, 40) },
	StarHero = { V(96, 72), V(118, 74) },
	SteelMutant = { V(107, 27), V(118, 27) },
	StingerHero = { V(99, 68), V(115, 70) },
	StoneGiant = { V(82, 38), V(97, 38) },
	StormMutant = { V(101, 55), V(117, 55) },
	StretchyHero = { V(75, 39), V(89, 39) },
	SymbioteVigilante = { V(109, 32), V(122, 34) },
	ThunderHero = { V(97, 55), V(112, 56) },
	TitaniumGuyHero = { V(106, 52), V(121, 52) },
	Trunk = { V(110, 76), V(124, 75) },
	TyranHero = { V(105, 55), V(121, 54) },
	VaspHero = { V(118, 53) },
	WhipFighter = { V(100, 34), V(114, 34) },
	WhirlgustHero = { V(102, 37), V(119, 38) },
	WingedHero = { V(105, 52), V(120, 52) },
	WingedJuan = { V(126, 62), V(145, 62) },
	WonderSkrollHero = { V(102, 52), V(118, 52) },
	WonderSkrollLieutenantHero = { V(92, 58), V(112, 58) },
	Wung = { V(102, 52), V(115, 52) },
	YellowcoatHero = { V(105, 96), V(127, 96) },
	ZapperHero = { V(92, 41), V(116, 43) },
}

function Scene.create(parent: Frame): TextButton
	local scene = Instance.new("TextButton")
	scene.Name = "AscendScene"
	scene.Text = ""
	scene.AutoButtonColor = false
	scene.BackgroundColor3 = BLACK
	scene.BackgroundTransparency = 1
	scene.BorderSizePixel = 0
	scene.AnchorPoint = V(0.5, 0.5)
	scene.Position = UDim2.fromScale(0.5, 0.5)
	scene.Size = UDim2.fromScale(3, 3)
	scene.Visible = false
	scene.ZIndex = 80
	scene.Parent = parent
	return scene
end

function Scene.preload(id: string, gift: boolean?)
	local alternate = if gift then Icons.MoreMenu.Rewards else Sheets.heroes[Art.id(id, true)].card.image
	local assets = { Sheets.heroes[id].card.image, alternate, BLOOM, GLOW, HAZE }
	task.spawn(function()
		local labels = {}
		for _, src in assets do
			local label = Instance.new("ImageLabel")
			label.Image = src
			table.insert(labels, label)
		end
		ContentProvider:PreloadAsync(labels)
		for _, label in labels do
			label:Destroy()
		end
	end)
end

local function ramp(t: number, a: number, b: number)
	return math.clamp((t - a) / (b - a), 0, 1)
end

local function ease(t: number, a: number, b: number)
	local p = ramp(t, a, b)
	return p * p * (3 - 2 * p)
end

local function pos(p: Vector2)
	return UDim2.fromScale(0.5 + p.X / 640, 0.5 + p.Y / 360)
end

local function size(w: number, h: number)
	return UDim2.fromScale(w / 640, h / 360)
end

local function frame(root: Instance, name: string, z: number, color: Color3?)
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = V(0.5, 0.5)
	f.Position = pos(Vector2.zero)
	f.BackgroundTransparency = if color then 0 else 1
	f.BackgroundColor3 = color or BLACK
	f.Size = UDim2.fromScale(1, 1)
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = root
	return f
end

local function sprite(root: Frame, name: string, src: string, z: number, tint: Color3)
	local img = Instance.new("ImageLabel")
	img.Name = name
	img.BackgroundTransparency = 1
	img.Image = src
	img.ImageColor3 = tint
	img.ScaleType = Enum.ScaleType.Fit
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	img.AnchorPoint = V(0.5, 0.5)
	img.Position = pos(Vector2.zero)
	img.Size = UDim2.fromScale(1, 1)
	img.ZIndex = z
	img.Parent = root
	return img
end

local function light(root: Frame, asset: string, z: number, tint: Color3)
	local img = sprite(root, "Glow", asset, z, tint)
	img.ResampleMode = Enum.ResamplerMode.Default
	img.ScaleType = Enum.ScaleType.Stretch
	return img
end

-- The stronger beat borrows the ascended silhouette. The quieter beat
-- returns to base. Leave the last half-second of the build completely empty.
local beats = {
	{ at = 0.94, echo = 1.18 },
	{ at = 1.99, echo = 2.21 },
	{ at = 2.68, echo = 2.86 },
	{ at = 3.15, echo = 3.30 },
	{ at = 3.51, echo = 3.64 },
	{ at = 3.81, echo = 3.91 },
}
local function heartbeat(stage: Frame)
	local nextBeat = 1
	local nextEcho = 1
	local opened = false
	local burst = false
	local function cue(id: string, pitch: number, volume: number)
		Sound.play(id, { reveal = stage, force = true, pitch = pitch, volume = volume })
	end
	return function(t: number)
		while nextBeat <= #beats and t >= beats[nextBeat].at do
			if t - beats[nextBeat].at < 0.1 then
				cue("prog_banner_slam", if nextBeat == #beats then 0.91 else 0.5 + 0.026 * nextBeat, 0.99)
				if nextBeat > 1 then
					cue("hatch_coil_zap", 0.78 + 0.12 * nextBeat, 0.12 + 0.032 * nextBeat)
				end
			end
			nextBeat += 1
		end
		while nextEcho <= #beats and t >= beats[nextEcho].echo do
			if t - beats[nextEcho].echo < 0.09 and nextEcho < #beats then
				cue("prog_banner_slam", 0.68 + 0.032 * nextEcho, 0.58)
			end
			nextEcho += 1
		end
		if not opened and t >= 4.69 then
			opened = true
			if t < 4.8 then
				cue("hatch_coil_zap", 1.24, 0.39)
			end
		end
		if not burst and t >= FLASH then
			burst = true
			if t < FLASH + 0.18 then
				cue("summon_burst_mythic", 0.86, 1)
				cue("prog_banner_slam", 0.52, 0.91)
			end
		end
		local i = nextBeat - 1
		if i < 1 or t >= BLACKOUT then
			return t >= RETURN, 0
		end
		local beat = beats[i]
		local echo = t >= beat.echo
		local age = t - (if echo then beat.echo else beat.at)
		local pulse = math.exp(-age * 15) * (if echo then 0.55 else 1)
		return i > 1 and not echo, pulse
	end
end

local function portraits(world: Frame, id: string, palette: Palette)
	local card = Sheets.heroes[Art.id(id, true)].card
	local function form(name: string, asset: string)
		local primary = sprite(world, name, asset, 5, BLACK)
		local edges = {}
		for i = 1, 4 do
			local edge = sprite(world, "Rim", asset, 4, if i % 2 == 0 then palette.glow else palette.light)
			table.insert(edges, edge)
		end
		return function(on: boolean, diameter: number, intensity: number, color: number)
			primary.Size = size(diameter, diameter)
			-- Keep both cards resident while the black curtain is up.
			primary.ImageTransparency = if on then 0 else 0.996
			primary.ImageColor3 = BLACK:Lerp(WHITE, color)
			for i, edge in edges do
				edge.Visible = on
				if on then
					local angle = i * math.pi / 2
					local offset = 1.6 + 1.4 * intensity
					edge.Position = pos(V(math.cos(angle), math.sin(angle)) * offset)
					edge.Size = primary.Size
					edge.ImageTransparency = 0.10 + 0.52 * color
				end
			end
		end,
			primary
	end
	local base = form("Base", Sheets.heroes[id].card.image)
	local final, art = form("Ascended", card.image)
	local glints = {}
	local anchors = eyes[id] or {}
	for _, point in anchors do
		local dot = frame(world, "Eye", 8, WHITE)
		local halo = light(world, GLOW, 7, palette.light)
		local flare = light(world, GLOW, 6, palette.glow)
		local norm = (point - card.size * 0.5) / math.max(card.size.X, card.size.Y)
		table.insert(glints, { dot = dot, halo = halo, flare = flare, norm = norm })
	end
	return function(t: number, transformed: boolean, diameter: number, pulse: number)
		local color = ease(t, FLASH, FLASH + 0.13)
		base(not transformed or not art.IsLoaded, diameter, pulse, 0)
		final(transformed, diameter, pulse, color)
		local open = ease(t, 4.66, 4.74) * (1 - ease(t, FLASH, FLASH + 0.1))
		for _, g in glints do
			local p = pos(g.norm * diameter)
			g.halo.Position = p
			g.flare.Position = p
			g.dot.Position = p
			g.dot.Size = size((if #glints == 1 then 10 else 5) * open, 3 * open)
			g.halo.Size = size(44 * open, 36 * open)
			g.flare.Size = size(173 * open, 6 * open)
		end
	end
end

-- The present stays intact until impact. Both the rocking frequency and the
-- lateral travel build continuously, independent of the render frame rate.
local function giftReveal(stage: Frame, world: Frame, id: string)
	local burst = if HeroDefinitions[id].rarity == "Mythic" then "summon_burst_mythic" else "summon_burst_legendary"
	local gift = sprite(world, "Gift", Icons.MoreMenu.Rewards, 5, WHITE)
	local hero = sprite(world, "Reward", Sheets.heroes[id].card.image, 5, WHITE)
	local ticks = { 1.03, 1.87, 2.54, 3.09, 3.54, 3.92, 4.23, 4.49, 4.71 }
	local nextTick = 1
	local popped = false
	return function(t: number, _transformed: boolean, diameter: number, _pulse: number)
		local age = t - FLASH
		local open = age >= 0
		gift.Visible = not open
		hero.ImageTransparency = if open then 0 else 0.996
		hero.Size = size(diameter, diameter)
		if open then
			if not popped and age < 0.18 then
				Sound.play("hatch_pop_big", { reveal = stage, force = true })
				Sound.play(burst, { reveal = stage, force = true, pitch = 0.94 })
			end
			popped = true
			return
		end
		while nextTick <= #ticks and t >= ticks[nextTick] do
			if t - ticks[nextTick] < 0.1 then
				Sound.play(if nextTick == #ticks then "hatch_crack_rumble" else "hatch_egg_hop", {
					reveal = stage,
					force = true,
					pitch = 0.72 + nextTick * 0.075,
					volume = 0.44 + nextTick * 0.06,
				})
			end
			nextTick += 1
		end
		local u = ramp(t, 0.72, FLASH)
		local phase = math.pi * 2 * (4 * u + 11 * u ^ 3)
		local strength = u * (0.25 + 0.75 * u)
		local rock = math.sin(phase)
		local x = (rock * 13 + math.sin(phase * 1.73) * 3) * strength
		local y = 38 * (1 - ease(t, 0.63, 1.14)) - math.abs(math.cos(phase)) * 10 * strength
		local expand = 1 - 0.13 * ease(age, -0.29, -0.13) + 0.49 * ease(age, -0.13, 0)
		local side = (115 + 26 * ease(t, 0.63, 1.17) + 40 * u * u) * expand
		gift.Position = pos(V(x, y))
		gift.Rotation = (18 * rock + 3 * math.cos(phase * 1.35)) * strength
		gift.Size = size(side, side)
	end
end

local function particles(stage: Frame, palette: Palette, gift: boolean)
	local rng = Random.new(771)
	local pixels = {}
	local fadeStart = if gift then FLASH else BLACKOUT
	for i = 1, 129 do
		local tint = if i % 7 == 0 then WHITE elseif i % 3 == 0 then palette.light else palette.glow
		if gift and i > 44 and i % 4 == 0 then
			tint = rgb(255, 54, 76)
		end
		local dot = frame(stage, "Pixel", if i % 9 == 0 then 5 else 2, tint)
		local theta = rng:NextNumber(0, math.pi * 2)
		table.insert(pixels, {
			dot = dot,
			axis = V(math.cos(theta), math.sin(theta)),
			phase = rng:NextNumber(),
			speed = rng:NextNumber(0.61, 1.3),
			side = rng:NextInteger(2, 5),
		})
	end
	return function(t: number, pulse: number)
		local age = t - FLASH
		local drift = ease(t, 1.72, 3.54) * (1 - ease(t, fadeStart - 0.14, fadeStart)) + 0.55 * ease(age, 0.12, 0.95)
		for i, p in pixels do
			local dot = p.dot
			if i <= 44 then
				local u = (p.phase + t * 0.16 * p.speed + 0.65 * ease(t, 2.4, 4)) % 1
				local x = p.axis.X * (113 + 54 * p.speed) + 11 * math.sin(9 * u + i)
				dot.Position = pos(V(x, 165 - 345 * u))
				dot.Size = size(p.side, p.side)
				dot.BackgroundTransparency = 1 - math.min(1, drift * math.sin(math.pi * u) * (0.65 + pulse * 0.35))
			else
				local v = ramp(age, p.phase * 0.15, 0.93 + p.phase * 0.42)
				dot.Visible = v > 0 and v < 1
				if dot.Visible then
					local r = 40 + (1 - (1 - v) ^ 4) * p.speed * 344
					dot.Position = pos(p.axis * r - V(0, 68 * v))
					local w = math.ceil(p.side * (1.9 - 1.6 * v))
					if gift and i % 4 == 0 then
						-- Strips of the red wrapping tumble out among the gold sparks.
						dot.Rotation = i * 31 + v * 540
						dot.Size = size(w, 2 * w)
					else
						dot.Size = size(w, w)
					end
					dot.BackgroundTransparency = ease(v, 0.32, 1)
				end
			end
		end
	end
end

local function titles(stage: Frame, id: string, palette: Palette, grade: number?)
	local function label(name: string, str: string, y: number, w: number, h: number, tint: Color3)
		local txt = Theme.text(name, str, tint, pos(V(0, y)), size(w, h), stage, { strokeThickness = 2, zIndex = 8 })
		txt.AnchorPoint = V(0.5, 0.5)
		return txt
	end
	local word = if grade then string.upper(HeroDefinitions[id].rarity) else "ASCENDED"
	local rarity = table.concat(string.split(word, ""), " ")
	local name = string.upper(Stats.displayName(id, grade == nil))
	if grade and grade > 0 then
		name ..= " +" .. grade
	end
	local rank = label("Rank", rarity, -144, 432, 22, palette.light)
	local title = label("Title", name, 121, 560, 31, WHITE)
	if grade then
		Theme.styleHeroGrade(title, grade)
	end
	local hint = label("Continue", "TAP TO CONTINUE", 158, 288, 11, palette.light)
	return function(t: number)
		local appear = ease(t, 5.45, 5.85)
		rank.Visible = t >= 5.45
		rank.Position = pos(V(0, -144 - 36 * (1 - appear)))
		title.Visible = t >= 5.59
		title.Position = pos(V(0, 121 + 33 * (1 - ease(t, 5.59, 5.91))))
		hint.Visible = t >= READY
	end
end

-- A reward's grade is zero for a new hero and positive for an upgrade.
function Scene.play(scene: TextButton, id: string, rewardGrade: number?)
	local gift = rewardGrade ~= nil
	local palette = if not gift then ASCENSION elseif HeroDefinitions[id].rarity == "Mythic" then MYTHIC else LEGENDARY
	local stage = frame(scene, "Stage", 1)
	stage.Size = UDim2.fromScale(1 / 3, 1 / 3)
	local world = frame(stage, "World", 4)
	local bloom = light(world, BLOOM, 1, palette.glow)
	local haze = light(world, HAZE, 2, palette.glow)
	local core = light(world, BLOOM, 3, palette.light)
	local upper = light(world, BLOOM, 3, palette.glow)
	local lower = light(world, BLOOM, 3, palette.glow)
	local drawHero = if gift then giftReveal(stage, world, id) else portraits(world, id, palette)
	local drawPixels = particles(stage, palette, gift)
	local drawTitle = titles(stage, id, palette, rewardGrade)
	local flash = frame(stage, "Flash", 7, WHITE)
	flash.Size = UDim2.fromScale(4, 4)
	local curtain = frame(stage, "Curtain", 9, BLACK)
	curtain.Size = UDim2.fromScale(4, 4)
	local beat = heartbeat(stage)
	local release = Sound.focusReveal(stage)
	local started = os.clock()
	scene.BackgroundColor3 = BLACK
	local function draw(t: number)
		local age = t - FLASH
		local arrival = if gift then ease(t, 0.63, 1.12) else ease(t, 0.89, 1.54)
		local tension = if gift then ramp(t, 0.8, FLASH) ^ 2 else ease(t, 1.64, 4)
		local transformed, pulse = false, 0
		if gift then
			pulse = if age < 0 then tension else 0
		else
			transformed, pulse = beat(t)
		end
		local impact = (1 - ramp(age, 0, 0.57)) ^ 3
		local shake = pulse * tension * 3.2
		local reveal = ease(t, FLASH - 0.045, FLASH)
		local y = (-12 + 2.7 * math.sin(t * 2.7)) * reveal
		world.Position = pos(V(math.sin(78 * t) * shake, y + math.cos(65 * t) * shake))
		local diameter = if t < (if gift then FLASH else RETURN)
			then 175 + arrival * 17 + 46 * tension + 14 * pulse
			else 207 + impact * 78
		local power = if age >= 0 then 0.40 + impact * 0.46 else 0.59 + 0.12 * tension + pulse * 0.27
		bloom.Size = size(diameter * 2.15, diameter * 2.1)
		bloom.ImageTransparency = 1 - power
		haze.Size = size(diameter * 1.72, diameter * 1.62)
		haze.ImageTransparency = 1 - power * 0.83
		haze.Rotation = t * 7
		core.Size = size(diameter * 1.62, diameter * 1.83)
		core.ImageTransparency = 1 - power
		-- Backlight the head and feet separately so tall silhouettes keep
		-- their outline without lighting the corners of the screen.
		upper.Position = pos(V(0, -diameter * 0.31))
		lower.Position = pos(V(0, diameter * 0.32))
		upper.Size = size(diameter * 1.48, diameter * 1.24)
		lower.Size = upper.Size
		upper.ImageTransparency = 1 - power * (1 - 0.82 * reveal)
		lower.ImageTransparency = upper.ImageTransparency
		drawHero(t, transformed, diameter, pulse)
		drawPixels(t, pulse)
		drawTitle(t)
		flash.BackgroundTransparency = 1 - reveal * (1 - ease(age, 0, 0.33))
		local brightness = if gift
			then arrival
			elseif t < BLACKOUT then arrival * (1 - ease(t, 3.94, BLACKOUT))
			else ease(t, RETURN, 4.65)
		-- Fade the menu to black first. The curtain also hides all preloaded
		-- sprites during the pause, including any leftover particles.
		local fade = ease(t, 0, 0.63)
		scene.BackgroundTransparency = 1 - fade
		curtain.BackgroundTransparency = brightness
		stage.Visible = fade >= 1
	end
	local connections: { RBXScriptConnection } = {}
	local function finish()
		for _, c in connections do
			c:Disconnect()
		end
		release()
		scene.Visible = false
		stage:Destroy()
	end
	table.insert(
		connections,
		scene.Activated:Connect(function()
			-- Ascensions and the like-and-join gift play in full: a tap only closes them once
			-- they're done.
			if os.clock() - started >= READY then
				finish()
			end
		end)
	)
	table.insert(connections, scene.Destroying:Connect(finish))
	table.insert(
		connections,
		RunService.RenderStepped:Connect(function()
			local t = os.clock() - started
			if t >= AUTO_CLOSE then
				finish()
			else
				draw(t)
			end
		end)
	)
	draw(0)
	scene.Visible = true
end

return Scene
