--!strict
-- Recruit artwork lives below the existing captions, particles and hero hitboxes.
local Features = game:GetService("ReplicatedStorage").Features
local Sheets = require(Features.Sprites.SpriteSheets)
local Icons = require(Features.UI.UiIcons)
local Scenery = {}

local function picture(parent: Frame, name: string, asset: string, x: number, y: number, w: number, h: number, z: number): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.Image = asset
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(x, y)
	image.Size = UDim2.fromScale(w, h)
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.ZIndex = z
	image.Parent = parent
	return image
end

local function shade(parent: Frame, color: Color3, rotation: number, stops: { NumberSequenceKeypoint }, z: number)
	local layer = Instance.new("Frame")
	layer.Name = "Atmosphere"
	layer.BorderSizePixel = 0
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundColor3 = color
	layer.ZIndex = z
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = rotation
	gradient.Transparency = NumberSequence.new(stops)
	gradient.Parent = layer
	layer.Parent = parent
end

local stop = NumberSequenceKeypoint.new
local rgb = Color3.fromRGB

-- Use a band of the original painting so the horizon sits near the hero's feet.
local function panorama(parent: Frame, map: string, top: number, height: number, light: Color3)
	local bg = Sheets.backgrounds[map]
	local image = picture(parent, map, bg.image, 0.5, 0.5, 1, 1, 1)
	image.ImageRectOffset = Vector2.new(0, top)
	image.ImageRectSize = Vector2.new(bg.size.X, height)
	image.ImageColor3 = light
end

local function accent(parent: Frame, hero: string, key: string, x: number, y: number, w: number, h: number, fade: number, angle: number?)
	local art = Sheets.heroes[hero]
	local fx = art and art.ultimateEffects[key]
	if not fx then return end
	local image = picture(parent, key, fx.image, x, y, w, h, 2)
	image.ImageTransparency = fade
	image.Rotation = angle or 0
end

function Scenery.limited(body: Frame)
	local function realm(name: string, x: number, map: string, light: Color3, fog: Color3)
		local world = Instance.new("Frame")
		world.Name = name
		world.BackgroundColor3 = fog
		world.Position = UDim2.fromScale(x, 0)
		world.Size = UDim2.fromScale(0.5, 1)
		world.BorderSizePixel = 0
		world.ZIndex = 1
		world.Parent = body
		panorama(world, map, 0, 540, light)
		shade(world, fog, 90, {stop(0, 0.44), stop(0.52, 0.91), stop(1, 0.2)}, 2)
	end
	realm("SkyPalace", 0, "OriginOdinMap", rgb(220, 237, 255), rgb(14, 53, 105))
	realm("Underworld", 0.5, "RaidDrDemiseMap", rgb(177, 255, 232), rgb(8, 41, 47))
	accent(body, "Hellene", "footRing", 0.745, 0.84, 0.32, 0.18, 0.18)
	accent(body, "ThunderHero", "burst", 0.24, 0.75, 0.35, 0.38, 0.38)
end

function Scenery.standard(body: Frame)
	panorama(body, "Infinite", 0, 354, rgb(225, 228, 255))
	shade(body, rgb(23, 12, 65), 90, {stop(0, 0.84), stop(0.45, 0.95), stop(1, 0.19)}, 2)
	for i, x in { 0.49, 0.70, 0.90 } do
		local pool = picture(body, "Starlight", Icons.ShockwaveRing, x, 0.822, 0.195, 0.105, 3)
		pool.ImageColor3 = if i == 2 then rgb(255, 218, 112) else rgb(131, 224, 255)
		pool.ImageTransparency = 0.24
	end
	accent(body, "MetalSurfer", "comet", 0.57, 0.15, 0.135, 0.065, 0.23, -18)
	accent(body, "MetalSurfer", "star", 0.805, 0.21, 0.032, 0.115, 0.18)
	accent(body, "MetalSurfer", "star", 0.407, 0.28, 0.021, 0.075, 0.22)
end

-- Each shot has its own camera crop and accent art. Sizes are fractions of the
-- wide banner, so the scenery stays aligned at every menu scale.
type Detail = { key: string, x: number, y: number, w: number, h: number, fade: number, angle: number? }
type Shot = { map: string, top: number, height: number, light: Color3, details: { Detail } }
local function fx(key: string, x: number, y: number, w: number, h: number, fade: number, angle: number?): Detail
	return { key = key, x = x, y = y, w = w, h = h, fade = fade, angle = angle }
end
local shots: { [string]: Shot } = {
	AngryHero = {
		map = "RaidGauntletTitanMap", top = 14, height = 338, light = rgb(255, 234, 215),
		details = {
			fx("crater", 0.74, 0.887, 0.38, 0.22, 0.07),
			fx("dust", 0.74, 0.76, 0.48, 0.32, 0.14),
			fx("debris", 0.575, 0.56, 0.12, 0.36, 0.03, -18),
			fx("rocks", 0.914, 0.64, 0.106, 0.38, 0.02, 10),
		},
	},
	Conqueror = {
		map = "BossRush", top = 12, height = 350, light = rgb(176, 202, 255),
		details = { fx("clock", 0.74, 0.50, 0.27, 0.98, 0.12), fx("oval", 0.74, 0.86, 0.31, 0.16, 0.12) },
	},
	Hellene = {
		map = "RaidDrDemiseMap", top = 0, height = 352, light = rgb(175, 255, 232),
		details = { fx("highRank", 0.74, 0.62, 0.46, 0.68, 0.1), fx("footRing", 0.74, 0.87, 0.35, 0.20, 0.06) },
	},
	JeanGravy = {
		map = "OriginDormamaMap", top = 0, height = 338, light = rgb(255, 220, 232),
		details = { fx("wings", 0.742, 0.44, 0.46, 0.83, 0.07), fx("wave", 0.74, 0.81, 0.43, 0.31, 0.18) },
	},
	MadRobot = {
		map = "RaidMadRobotMap", top = 0, height = 340, light = rgb(255, 226, 216),
		details = { fx("cracks", 0.74, 0.87, 0.46, 0.24, 0.1), fx("charge", 0.74, 0.45, 0.30, 0.84, 0.45) },
	},
	MetalSurfer = {
		map = "Infinite", top = 0, height = 316, light = rgb(187, 222, 255),
		details = { fx("comet", 0.578, 0.23, 0.18, 0.095, 0.11, -22), fx("nova", 0.90, 0.29, 0.065, 0.23, 0.15), fx("blast", 0.65, 0.84, 0.39, 0.13, 0.22, -5) },
	},
	MindProfessor = {
		map = "OriginTheCreatorMap", top = 10, height = 345, light = rgb(231, 183, 255),
		details = { fx("waveform", 0.74, 0.465, 0.51, 0.58, 0.18), fx("ellipse", 0.74, 0.47, 0.39, 0.82, 0.23) },
	},
	RingHero = {
		map = "OriginXuWenxuMap", top = 0, height = 340, light = rgb(255, 240, 218),
		details = { fx("ring", 0.54, 0.36, 0.155, 0.21, 0.04, -19), fx("ring", 0.90, 0.58, 0.13, 0.18, 0.08, 155) },
	},
	SentiRobot = {
		map = "RoboticsLab", top = 51, height = 325, light = rgb(210, 192, 229),
		details = { fx("lock", 0.74, 0.48, 0.25, 0.89, 0.46), fx("streak", 0.569, 0.54, 0.17, 0.044, 0.16, -16) },
	},
	SkullRider = {
		map = "HellsKitchen", top = 44, height = 325, light = rgb(255, 184, 146),
		details = { fx("sigil", 0.74, 0.43, 0.22, 0.80, 0.26), fx("ground", 0.74, 0.77, 0.47, 0.33, 0.04), fx("fire", 0.91, 0.69, 0.15, 0.49, 0.16) },
	},
	SorcererHero = {
		map = "OriginElevatedEvolusionaryMap", top = 0, height = 338, light = rgb(227, 194, 255),
		details = { fx("mandala", 0.74, 0.5, 0.28, 1, 0.06), fx("portal", 0.56, 0.54, 0.09, 0.61, 0.11), fx("portal", 0.915, 0.48, 0.078, 0.52, 0.11) },
	},
	StormMutant = {
		map = "NewYork", top = 0, height = 211, light = rgb(156, 196, 255),
		details = { fx("forkedBolt", 0.57, 0.31, 0.17, 0.69, 0.06), fx("sideBolt", 0.895, 0.32, 0.19, 0.38, 0.03, -32), fx("floorSpiral", 0.74, 0.836, 0.41, 0.27, 0.09) },
	},
	ThunderHero = {
		map = "OriginOdinMap", top = 0, height = 342, light = rgb(189, 222, 255),
		details = { fx("skyBolt", 0.56, 0.37, 0.14, 0.8, 0.04), fx("bolt2", 0.90, 0.34, 0.13, 0.76, 0.04), fx("cracks", 0.74, 0.87, 0.43, 0.19, 0.11) },
	},
}

function Scenery.featured(parent: Frame, heroId: string)
	parent:ClearAllChildren()
	local shot = shots[heroId]
	if not shot then
		panorama(parent, "Infinite", 0, 354, rgb(220, 228, 255))
		return
	end
	panorama(parent, shot.map, shot.top, shot.height, shot.light)
	for _, d in shot.details do
		accent(parent, heroId, d.key, d.x, d.y, d.w, d.h, d.fade, d.angle)
	end
	shade(parent, rgb(10, 9, 28), 90, {stop(0, 0.70), stop(0.35, 1), stop(0.73, 1), stop(1, 0.45)}, 3)
end

return Scenery
