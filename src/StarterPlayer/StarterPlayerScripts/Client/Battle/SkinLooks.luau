--!strict
-- What a skin changes in its hero's ultimate scenes besides the pieces, which are the skin's own already: the shade
-- over the arena, a color the scene lays on a piece, and where the hands (or the chest, the gaze, the hammer) are in
-- the skin's ultimate pose. A scene asks with its own value, and gets that back for any other skin or none. The New
-- Year skins (docs/SKINS.md): midnight and gold. A scene with more colors of its own keeps its SKIN_LOOKS.

local FighterScene = require(script.Parent.FighterScene)

type Scene = FighterScene.Scene
-- The scene, or a later stage of it (FighterScene.Later).
type Wearer = { skin: string? }
type Look = {
	wash: Color3?,
	-- The light that fills the arena for a moment when the big hit lands.
	glare: Color3?,
	tint: Color3?,
	rim: ColorSequence?,
	-- By the name the scene asks for, in the scene's own measure: widths across and heights up from the feet
	-- (scene.onHero), or heights both ways (FighterScene.fromFeet) for Jean Gravy, Mad Robot and
	-- Metal Surfer.
	points: { [string]: Vector2 }?,
}

local MIDNIGHT = Color3.fromRGB(24, 17, 5)
local EMBER = Color3.fromRGB(62, 30, 2)
-- The pieces are gold already.
local PLAIN = Color3.new(1, 1, 1)
local CHAMPAGNE = Color3.fromRGB(255, 236, 176)

local LOOKS: { [string]: Look } = {
	-- His green and the robot's red are still theirs, so their shades stay.
	AngryHeroNewYear = { points = { origin = Vector2.new(0.1, 0.52) } },
	JeanGravyNewYear = {
		wash = EMBER,
		points = { backHand = Vector2.new(-0.27, 0.84), frontHand = Vector2.new(0.35, 0.88) },
	},
	MadRobotNewYear = { points = { chest = Vector2.new(0.08, 0.6) } },
	MetalSurferNewYear = {
		wash = MIDNIGHT,
		points = { hand = Vector2.new(0.33, 0.76), boardBack = Vector2.new(-0.3, 0.06) },
	},
	ThunderHeroNewYear = {
		wash = MIDNIGHT,
		rim = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 176, 38)),
			ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 246, 206)),
			ColorSequenceKeypoint.new(0.65, Color3.fromRGB(255, 205, 82)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(214, 130, 18)),
		}),
		points = { hammer = Vector2.new(-0.4, 1) },
	},
	SorcererHeroNewYear = { wash = MIDNIGHT, tint = PLAIN, points = { hand = Vector2.new(0.48, 0.74) } },
	SkullRiderNewYear = {
		wash = EMBER,
		points = { gaze = Vector2.new(0.13, 0.7), hand = Vector2.new(0.54, 0.61) },
	},
	QuantumLightNewYear = { wash = MIDNIGHT },
	StormMutantNewYear = {
		wash = MIDNIGHT,
		points = { backPalm = Vector2.new(-0.33, 0.77), frontPalm = Vector2.new(0.5, 0.79) },
	},
	MindProfessorNewYear = {
		wash = MIDNIGHT,
		points = {
			head = Vector2.new(0, 0.83),
			backTemple = Vector2.new(-0.18, 0.72),
			frontTemple = Vector2.new(0.16, 0.72),
		},
	},
	HelleneNewYear = {
		wash = MIDNIGHT,
		points = {
			backHand = Vector2.new(-0.36, 0.66),
			frontHand = Vector2.new(0.5, 0.67),
			crown = Vector2.new(0.13, 0.9),
		},
	},
	RingHeroNewYear = { wash = EMBER, points = { hand = Vector2.new(0.36, 0.51) } },
	ConquerorNewYear = {
		wash = MIDNIGHT,
		tint = Color3.fromRGB(255, 190, 96),
		points = {
			belt = Vector2.new(0.12, 0.5),
			backHand = Vector2.new(-0.48, 0.63),
			frontHand = Vector2.new(0.55, 0.63),
		},
	},
	SentiRobotNewYear = { wash = MIDNIGHT, points = { chest = Vector2.new(0.1, 0.56) } },
	CantoHeroNewYear = {
		wash = MIDNIGHT,
		glare = CHAMPAGNE,
		points = { backHand = Vector2.new(-0.39, 0.66), frontHand = Vector2.new(0.41, 0.66) },
	},
	LivingBeamHeroNewYear = {
		wash = MIDNIGHT,
		glare = CHAMPAGNE,
		points = { hands = Vector2.new(0.48, 0.55) },
	},
	WonderSkrollHeroNewYear = {
		wash = MIDNIGHT,
		points = { low = Vector2.new(0.42, 0.55), high = Vector2.new(-0.24, 0.92) },
	},
	MoleGuyGagintoHeroNewYear = { points = { staff = Vector2.new(-0.08, 1) } },
	ExudosHeroNewYear = {
		wash = MIDNIGHT,
		points = { backHand = Vector2.new(-0.39, 0.78), frontHand = Vector2.new(0.44, 0.8) },
	},
	HappyHoganNewYear = { wash = MIDNIGHT },
}

local SkinLooks = {}

local function lookOf(scene: Wearer): Look?
	return if scene.skin then LOOKS[scene.skin] else nil
end

-- The shade over the arena.
function SkinLooks.wash(scene: Wearer, own: Color3): Color3
	local look = lookOf(scene)
	return (if look then look.wash else nil) or own
end

-- The light when the big hit lands.
function SkinLooks.glare(scene: Wearer, own: Color3): Color3
	local look = lookOf(scene)
	return (if look then look.glare else nil) or own
end

-- The color the scene lays on a piece.
function SkinLooks.tint(scene: Wearer, own: Color3): Color3
	local look = lookOf(scene)
	return (if look then look.tint else nil) or own
end

-- The colors around a ring.
function SkinLooks.rim(scene: Wearer, own: ColorSequence): ColorSequence
	local look = lookOf(scene)
	return (if look then look.rim else nil) or own
end

-- A point on the hero in the ultimate pose.
function SkinLooks.point(scene: Wearer, name: string, own: Vector2): Vector2
	local look = lookOf(scene)
	return (if look and look.points then look.points[name] else nil) or own
end

-- The same on the screen, for a scene whose own place isn't measured in his widths and heights.
function SkinLooks.at(scene: Scene, name: string, own: UDim2): UDim2
	local look = lookOf(scene)
	local point = if look and look.points then look.points[name] else nil
	return if point then scene.onHero(point) else own
end

return SkinLooks
