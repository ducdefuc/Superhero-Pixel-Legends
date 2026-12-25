--!strict
-- Recruit artwork lives below the existing captions, particles and hero hitboxes.
--
-- A banner fills the whole page (its stage). The heroes stand in the scene, the stage's top SCENE
-- share, and the recruit buttons lie over the darker floor below it. Everything placed on a scene
-- here is a fraction of the scene.
local Features = game:GetService("ReplicatedStorage").Features
local Sheets = require(Features.Sprites.SpriteSheets)
local Scenery = {
	SCENE = 0.69,
	-- The featured hero and the art around it stand this far left of where `shots` puts them, clear
	-- of the timer and pity boxes in the top right corner.
	FEATURED_SHIFT = -0.14,
}
local SCENE = Scenery.SCENE

local function picture(
	parent: Frame,
	name: string,
	asset: string,
	x: number,
	y: number,
	w: number,
	h: number,
	z: number
): ImageLabel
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

-- Use a band of the original painting so the horizon sits near the hero's feet. The band fills the
-- scene, and the painting goes on below it as far as it reaches.
local function panorama(parent: Frame, map: string, top: number, height: number, light: Color3)
	local bg = Sheets.backgrounds[map]
	local rows = math.min(height / SCENE, bg.size.Y - top)
	local shown = rows / height * SCENE
	local image = picture(parent, map, bg.image, 0.5, shown / 2, 1, shown, 1)
	image.ImageRectOffset = Vector2.new(0, top)
	image.ImageRectSize = Vector2.new(bg.size.X, rows)
	image.ImageColor3 = light
end

-- The scene's own box on a stage, moved sideways by `shift`.
local function sceneBox(parent: Frame, shift: number): Frame
	local box = Instance.new("Frame")
	box.Name = "SceneArt"
	box.BackgroundTransparency = 1
	box.Position = UDim2.fromScale(shift, 0)
	box.Size = UDim2.fromScale(1, SCENE)
	box.ZIndex = 2
	box.Parent = parent
	return box
end

local function accent(
	parent: Frame,
	hero: string,
	key: string,
	x: number,
	y: number,
	w: number,
	h: number,
	fade: number,
	angle: number?
)
	local art = Sheets.heroes[hero]
	local fx = art and art.ultimateEffects[key]
	if not fx then
		return
	end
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
		-- The painting ends with the scene: it sinks into the fog before that.
		shade(
			world,
			fog,
			90,
			{ stop(0, 0.44), stop(0.52 * SCENE, 0.91), stop(0.84 * SCENE, 0.4), stop(SCENE - 0.01, 0), stop(1, 0) },
			2
		)
	end
	realm("SkyPalace", 0, "OriginOdinMap", rgb(220, 237, 255), rgb(14, 53, 105))
	realm("Underworld", 0.5, "RaidDrDemiseMap", rgb(177, 255, 232), rgb(8, 41, 47))
	local box = sceneBox(body, 0)
	accent(box, "Hellene", "footRing", 0.69, 0.785, 0.29, 0.165, 0.18)
	accent(box, "ThunderHero", "burst", 0.30, 0.69, 0.32, 0.35, 0.38)
end

-- What the DR DEMISE banner animates.
export type DemiseScene = { rune: ImageLabel, bolts: { ImageLabel }, sparks: { ImageLabel } }

-- DR DEMISE (the EMPEROR GOD event): his castle under its green storm, and at `heroX` his rune circle, two
-- bolts and the sparks around him.
function Scenery.drDemise(body: Frame, heroX: number): DemiseScene
	local bg = Sheets.backgrounds.RaidDrDemiseMap
	-- The painting at its own shape: the page is as wide as it, and shows this many of its rows.
	local image = picture(body, "RaidDrDemiseMap", bg.image, 0.5, 0.5, 1, 1, 1)
	image.ImageRectOffset = Vector2.new(0, 26)
	image.ImageRectSize = Vector2.new(bg.size.X, 410)
	image.ImageColor3 = rgb(208, 236, 220)
	-- Darker behind the texts and under the recruit buttons.
	shade(body, rgb(4, 14, 16), 0, { stop(0, 0.16), stop(0.30, 0.36), stop(0.48, 0.86), stop(1, 0.80) }, 2)
	shade(body, rgb(4, 14, 16), 90, {
		stop(0, 0.55),
		stop(0.35 * SCENE, 0.95),
		stop(0.80 * SCENE, 0.95),
		stop(SCENE, 0.45),
		stop(0.82, 0.16),
		stop(1, 0.08),
	}, 2)

	local box = sceneBox(body, 0)
	box.ZIndex = 3
	accent(box, "DrDemice", "ground", heroX, 0.905, 0.36, 0.19, 0.05)
	local pieces = Sheets.heroes.DrDemice.ultimateEffects
	local function piece(name: string, key: string, x: number, y: number, size: number, z: number): ImageLabel
		local made = picture(box, name, pieces[key].image, x, y, 1, size, z)
		made.ScaleType = Enum.ScaleType.Fit
		return made
	end
	-- So big that it frames him; its top runs off the page.
	local rune = piece("Rune", "innerRune", heroX, 0.47, 1.24, 4)
	local bolts = {
		piece("BoltLeft", "boltA", heroX - 0.19, 0.30, 0.30, 5),
		piece("BoltRight", "boltB", heroX + 0.18, 0.36, 0.34, 5),
	}
	local sparks = {}
	for index, at in { { -0.20, 0.20 }, { 0.17, 0.66 }, { -0.17, 0.74 }, { 0.13, 0.12 }, { -0.23, 0.48 } } do
		table.insert(sparks, piece(`Spark{index}`, "sparkle", heroX + at[1], at[2], 0.14, 5))
	end
	return { rune = rune, bolts = bolts, sparks = sparks }
end

-- Each featured hero's shot has its own camera crop and accent art. Sizes are fractions of the
-- scene, so the scenery stays aligned at every menu scale.
type Detail = { key: string, x: number, y: number, w: number, h: number, fade: number, angle: number? }
type Shot = { map: string, top: number, height: number, light: Color3, details: { Detail } }
local function fx(key: string, x: number, y: number, w: number, h: number, fade: number, angle: number?): Detail
	return { key = key, x = x, y = y, w = w, h = h, fade = fade, angle = angle }
end
local shots: { [string]: Shot } = {
	AngryHero = {
		map = "RaidGauntletTitanMap",
		top = 14,
		height = 338,
		light = rgb(255, 234, 215),
		details = {
			fx("crater", 0.74, 0.887, 0.38, 0.22, 0.07),
			fx("dust", 0.74, 0.76, 0.48, 0.32, 0.14),
			fx("debris", 0.575, 0.56, 0.12, 0.36, 0.03, -18),
			fx("rocks", 0.914, 0.64, 0.106, 0.38, 0.02, 10),
		},
	},
	Conqueror = {
		map = "BossRush",
		top = 12,
		height = 350,
		light = rgb(176, 202, 255),
		details = { fx("clock", 0.74, 0.50, 0.27, 0.98, 0.12), fx("oval", 0.74, 0.86, 0.31, 0.16, 0.12) },
	},
	CantoHero = {
		map = "TenRingsTemple",
		top = 0,
		height = 340,
		light = rgb(196, 255, 218),
		details = {
			fx("circle", 0.74, 0.47, 0.42, 0.75, 0.12),
			fx("flash", 0.56, 0.3, 0.09, 0.15, 0.08),
			fx("shards", 0.915, 0.34, 0.13, 0.21, 0.1, 20),
		},
	},
	Hellene = {
		map = "RaidDrDemiseMap",
		top = 0,
		height = 352,
		light = rgb(175, 255, 232),
		details = { fx("highRank", 0.74, 0.62, 0.46, 0.68, 0.1), fx("footRing", 0.74, 0.87, 0.35, 0.20, 0.06) },
	},
	JeanGravy = {
		map = "OriginDormamaMap",
		top = 0,
		height = 338,
		light = rgb(255, 220, 232),
		details = { fx("wings", 0.742, 0.44, 0.46, 0.83, 0.07), fx("wave", 0.74, 0.81, 0.43, 0.31, 0.18) },
	},
	LivingBeamHero = {
		map = "QuantumLab",
		top = 0,
		height = 340,
		light = rgb(255, 204, 250),
		details = {
			fx("star", 0.74, 0.46, 0.5, 0.56, 0.14),
			fx("beam", 0.565, 0.8, 0.2, 0.09, 0.1, -10),
			fx("spark", 0.915, 0.3, 0.1, 0.18, 0.08),
		},
	},
	MadRobot = {
		map = "RaidMadRobotMap",
		top = 0,
		height = 340,
		light = rgb(255, 226, 216),
		details = { fx("cracks", 0.74, 0.87, 0.46, 0.24, 0.1), fx("charge", 0.74, 0.45, 0.30, 0.84, 0.45) },
	},
	MetalSurfer = {
		map = "Infinite",
		top = 0,
		height = 316,
		light = rgb(187, 222, 255),
		details = {
			fx("comet", 0.578, 0.23, 0.18, 0.095, 0.11, -22),
			fx("nova", 0.90, 0.29, 0.065, 0.23, 0.15),
			fx("blast", 0.65, 0.84, 0.39, 0.13, 0.22, -5),
		},
	},
	MindProfessor = {
		map = "OriginTheCreatorMap",
		top = 10,
		height = 345,
		light = rgb(231, 183, 255),
		details = { fx("waveform", 0.74, 0.465, 0.51, 0.58, 0.18), fx("ellipse", 0.74, 0.47, 0.39, 0.82, 0.23) },
	},
	QuantumLight = {
		map = "CelestialTeflanMap",
		top = 0,
		height = 342,
		light = rgb(205, 240, 255),
		details = {
			fx("star", 0.74, 0.46, 0.36, 0.86, 0.12),
			fx("streak", 0.57, 0.3, 0.2, 0.16, 0.08, -18),
			fx("cross", 0.915, 0.32, 0.13, 0.22, 0.08),
			fx("ring", 0.74, 0.86, 0.38, 0.2, 0.12),
		},
	},
	RingHero = {
		map = "OriginXuWenxuMap",
		top = 0,
		height = 340,
		light = rgb(255, 240, 218),
		details = { fx("ring", 0.54, 0.36, 0.155, 0.21, 0.04, -19), fx("ring", 0.90, 0.58, 0.13, 0.18, 0.08, 155) },
	},
	SentiRobot = {
		map = "RoboticsLab",
		top = 51,
		height = 325,
		light = rgb(210, 192, 229),
		details = { fx("lock", 0.74, 0.48, 0.25, 0.89, 0.46), fx("streak", 0.569, 0.54, 0.17, 0.044, 0.16, -16) },
	},
	SkullRider = {
		map = "HellsKitchen",
		top = 44,
		height = 325,
		light = rgb(255, 184, 146),
		details = {
			fx("sigil", 0.74, 0.43, 0.22, 0.80, 0.26),
			fx("ground", 0.74, 0.77, 0.47, 0.33, 0.04),
			fx("fire", 0.91, 0.69, 0.15, 0.49, 0.16),
		},
	},
	SorcererHero = {
		map = "OriginElevatedEvolusionaryMap",
		top = 0,
		height = 338,
		light = rgb(227, 194, 255),
		details = {
			fx("mandala", 0.74, 0.5, 0.28, 1, 0.06),
			fx("portal", 0.56, 0.54, 0.09, 0.61, 0.11),
			fx("portal", 0.915, 0.48, 0.078, 0.52, 0.11),
		},
	},
	StormMutant = {
		map = "NewYork",
		top = 0,
		height = 211,
		light = rgb(156, 196, 255),
		details = {
			fx("forkedBolt", 0.57, 0.31, 0.17, 0.69, 0.06),
			fx("sideBolt", 0.895, 0.32, 0.19, 0.38, 0.03, -32),
			fx("floorSpiral", 0.74, 0.836, 0.41, 0.27, 0.09),
		},
	},
	ThunderHero = {
		map = "OriginOdinMap",
		top = 0,
		height = 342,
		light = rgb(189, 222, 255),
		details = {
			fx("skyBolt", 0.56, 0.37, 0.14, 0.8, 0.04),
			fx("bolt2", 0.90, 0.34, 0.13, 0.76, 0.04),
			fx("cracks", 0.74, 0.87, 0.43, 0.19, 0.11),
		},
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
	local box = sceneBox(parent, Scenery.FEATURED_SHIFT)
	for _, d in shot.details do
		accent(box, heroId, d.key, d.x, d.y, d.w, d.h, d.fade, d.angle)
	end
	shade(parent, rgb(10, 9, 28), 90, {
		stop(0, 0.70),
		stop(0.35 * SCENE, 1),
		stop(0.73 * SCENE, 1),
		stop(SCENE, 0.5),
		stop(0.82, 0.16),
		stop(1, 0.08),
	}, 3)
end

return Scenery
