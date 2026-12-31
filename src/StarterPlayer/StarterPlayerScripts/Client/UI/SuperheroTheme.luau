--!strict
-- Reusable Comic-Tech Arcade UI kit for Superhero Pixel Legends.
-- Renders buttons, left-rail navigation tiles, and notification badges using true
-- hand-pixelled 9-slice sprites (ScaleType.Slice + ResampleMode.Pixelated) with stepped
-- pixel corners, crisp 1px dark comic ink outlines, and chunky 3D pixel arcade bevels.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local Rainbow = require(script.Parent.Rainbow)

export type ButtonPalette = {
	top: Color3,
	mid: Color3,
	deep: Color3,
	text: Color3?,
	rim: Color3?,
	-- Optional explicit 9-slice button texture id (auto-picked from color if omitted).
	slice: string?,
	-- Darkens the texture: a color with no texture of its own (BUTTONS.Black).
	tint: Color3?,
}

export type Panel = {
	root: Frame,
	shadow: Frame,
	rim: Frame,
	rimGradient: UIGradient,
	rimStroke: UIStroke,
	body: Frame,
	rivets: { Frame },
}

export type ArcadeButton = {
	root: TextButton,
	shadow: Frame,
	face: ImageLabel,
	label: TextLabel,
	icon: ImageLabel?,
	setPalette: (palette: ButtonPalette) -> (),
	setText: (text: string) -> (),
	setIcon: (image: string) -> (),
}

export type SidebarTile = {
	root: TextButton,
	face: ImageLabel,
	icon: ImageLabel,
	iconShadow: ImageLabel,
	label: TextLabel,
	notifyDot: ImageLabel,
	setNotify: (visible: boolean) -> (),
	setActive: (active: boolean) -> (),
}

export type Meter = {
	track: Frame,
	fill: Frame,
	fillGradient: UIGradient,
	gleam: Frame,
	label: TextLabel?,
	setFillColor: (light: Color3, main: Color3) -> (),
	setValue: (ratio: number, duration: number?) -> (),
}

export type Modal = {
	shade: TextButton,
	panel: Panel,
	panelScale: UIScale,
	titleLabel: TextLabel,
	closeButton: ArcadeButton,
	backButton: ArcadeButton?,
	content: Frame,
}

export type RarityBadge = {
	root: Frame,
	gradient: UIGradient,
	stroke: UIStroke,
	label: TextLabel,
}

local COLORS = {
	Ink = Color3.fromRGB(10, 13, 22),
	NavyTop = Color3.fromRGB(27, 39, 72),
	NavyBottom = Color3.fromRGB(13, 19, 38),
	PlateTop = Color3.fromRGB(34, 49, 88),
	PlateBottom = Color3.fromRGB(18, 27, 52),
	Inset = Color3.fromRGB(11, 16, 32),
	Track = Color3.fromRGB(8, 12, 24),
	DownPlateTop = Color3.fromRGB(46, 44, 54),
	DownPlateBottom = Color3.fromRGB(28, 26, 34),

	GoldLight = Color3.fromRGB(255, 238, 146),
	Gold = Color3.fromRGB(250, 198, 52),
	GoldDeep = Color3.fromRGB(182, 114, 18),

	SteelLight = Color3.fromRGB(168, 192, 228),
	Steel = Color3.fromRGB(86, 108, 152),
	SteelDeep = Color3.fromRGB(42, 56, 88),

	CrimsonLight = Color3.fromRGB(255, 118, 124),
	Crimson = Color3.fromRGB(224, 46, 64),
	CrimsonDeep = Color3.fromRGB(134, 18, 36),

	CobaltLight = Color3.fromRGB(116, 158, 255),
	Cobalt = Color3.fromRGB(56, 102, 238),
	CobaltDeep = Color3.fromRGB(28, 52, 148),

	CyanLight = Color3.fromRGB(158, 246, 255),
	Cyan = Color3.fromRGB(44, 200, 255),
	CyanDeep = Color3.fromRGB(18, 110, 198),

	EmeraldLight = Color3.fromRGB(132, 255, 174),
	Emerald = Color3.fromRGB(42, 206, 108),
	EmeraldDeep = Color3.fromRGB(16, 118, 58),

	AmberLight = Color3.fromRGB(255, 226, 118),
	Amber = Color3.fromRGB(246, 162, 30),
	AmberDeep = Color3.fromRGB(166, 90, 12),

	PurpleLight = Color3.fromRGB(218, 158, 255),
	Purple = Color3.fromRGB(148, 78, 238),
	PurpleDeep = Color3.fromRGB(78, 34, 148),

	SlateLight = Color3.fromRGB(98, 112, 146),
	Slate = Color3.fromRGB(54, 66, 96),
	SlateDeep = Color3.fromRGB(28, 36, 56),

	White = Color3.fromRGB(255, 255, 255),
	OffWhite = Color3.fromRGB(228, 238, 255),
	Muted = Color3.fromRGB(144, 162, 198),

	Rarity = {
		Rare = Color3.fromRGB(68, 178, 255),
		Epic = Color3.fromRGB(190, 96, 255),
		Legendary = Color3.fromRGB(255, 190, 44),
		Mythic = Color3.fromRGB(255, 68, 132),
		Secret = Color3.fromRGB(168, 48, 255),
		Divine = Color3.fromRGB(76, 218, 255),
		-- Not a rarity: a hero only an event gives (HeroDefinitions' `look`). Where one color has to do, the rainbow's green.
		Limited = Color3.fromRGB(92, 242, 178),
	} :: { [string]: Color3 },
}

local SLICES = UiIcons.Slices
local BTN_SLICE_CENTER = Rect.new(21, 18, 51, 51)
local TILE_SLICE_CENTER = Rect.new(21, 21, 63, 57)

local PALETTES = {
	PlayTile = {
		top = Color3.fromRGB(248, 96, 86),
		mid = COLORS.Crimson,
		deep = COLORS.CrimsonDeep,
		text = COLORS.White,
		slice = SLICES.Tiles.Crimson,
	},
	HeroesTile = {
		top = Color3.fromRGB(94, 140, 255),
		mid = COLORS.Cobalt,
		deep = COLORS.CobaltDeep,
		text = COLORS.White,
		slice = SLICES.Tiles.Cobalt,
	},
	PetsTile = {
		top = Color3.fromRGB(98, 236, 150),
		mid = COLORS.Emerald,
		deep = COLORS.EmeraldDeep,
		text = COLORS.White,
		slice = SLICES.Tiles.Emerald,
	},
	BagTile = {
		top = Color3.fromRGB(255, 192, 84),
		mid = COLORS.Amber,
		deep = COLORS.AmberDeep,
		text = COLORS.White,
		slice = SLICES.Tiles.Amber,
	},
	MoreTile = {
		top = Color3.fromRGB(104, 224, 255),
		mid = COLORS.Cyan,
		deep = COLORS.CyanDeep,
		text = COLORS.White,
		slice = SLICES.Tiles.Cyan,
	},
	ShopTile = {
		top = Color3.fromRGB(226, 78, 184),
		mid = Color3.fromRGB(166, 36, 138),
		deep = Color3.fromRGB(106, 18, 96),
		text = COLORS.White,
		slice = SLICES.Tiles.Magenta,
	},
	PauseIdle = {
		top = Color3.fromRGB(118, 106, 224),
		mid = Color3.fromRGB(82, 70, 186),
		deep = Color3.fromRGB(46, 38, 118),
		text = COLORS.White,
		slice = SLICES.Buttons.Purple,
	},
	PauseActive = {
		top = Color3.fromRGB(255, 198, 66),
		mid = Color3.fromRGB(232, 134, 18),
		deep = COLORS.AmberDeep,
		text = COLORS.White,
		slice = SLICES.Buttons.Gold,
	},
	SpeedNormal = {
		top = Color3.fromRGB(74, 184, 248),
		mid = Color3.fromRGB(36, 138, 218),
		deep = Color3.fromRGB(18, 78, 148),
		text = COLORS.White,
		slice = SLICES.Buttons.Cyan,
	},
	SpeedFast = {
		top = COLORS.CyanLight,
		mid = COLORS.Cyan,
		deep = COLORS.CyanDeep,
		text = COLORS.White,
		slice = SLICES.Buttons.Cyan,
	},
	SpeedMax = {
		top = Color3.fromRGB(255, 208, 64),
		mid = Color3.fromRGB(234, 142, 20),
		deep = COLORS.AmberDeep,
		text = COLORS.White,
		slice = SLICES.Buttons.Gold,
	},
	AutoOff = {
		top = COLORS.SlateLight,
		mid = COLORS.Slate,
		deep = COLORS.SlateDeep,
		text = COLORS.OffWhite,
		slice = SLICES.Buttons.Slate,
	},
	AutoOn = {
		top = Color3.fromRGB(86, 232, 138),
		mid = COLORS.Emerald,
		deep = COLORS.EmeraldDeep,
		text = COLORS.White,
		slice = SLICES.Buttons.Emerald,
	},
	-- Every LEAVE (owner, 2026-12-16: all leave buttons red): on result screens and the battle's
	-- LEAVE row.
	Leave = {
		top = Color3.fromRGB(246, 86, 98),
		mid = COLORS.Crimson,
		deep = COLORS.CrimsonDeep,
		text = COLORS.White,
		slice = SLICES.Buttons.Crimson,
	},
	Summon = {
		top = COLORS.GoldLight,
		mid = COLORS.Gold,
		deep = COLORS.AmberDeep,
		text = COLORS.White,
		slice = SLICES.Buttons.Gold,
	},
}

-- What a menu button's color means in most menus (owner, 2026-12-25). Take a button's color
-- from here, by what the button does:
--   Red     fight, leave, cancel, stop, remove, sell
--   Green   equip, claim, buy, accept, play again, ON
--   Gold    the chosen tab, level up, roll
--   Cobalt  the other tabs, filters, arrows
--   Cyan    back, info, smaller actions
--   Purple  ascend, Infinity Gems, gifts, needs a gamepass
--   Slate   only OFF, or can't be pressed (Disabled: the same with fainter text)
--   Orange  the HARD difficulty, between NORMAL's green and NIGHTMARE's red
--   Black   under rainbow words (owner, 2026-12-25), where every color of the rainbow shows: LIMITED, SUPER LUCK
--           and the chosen INFINITY RECRUIT. Its raised edges are UI/RainbowEdge.luau
-- The owner keeps these as they are (2026-12-25), so don't bring them into line:
--   the GEAR screen's forge look (Ember, Iron and Brass), CELESTIAL RUSH's purple, and PLAY's cards, each
--   button in its own mode's color;
--   Slate for what isn't chosen: PASSIVE, INDEX > TEAM-UPS, BASE FORM, a hero preview's LV. 100, SETTINGS,
--   LEADERBOARD, the AUCTION HOUSE and the emblem AUTO ROLL, whose chosen ROLL UNTIL is Cobalt;
--   Gold for a won stage's REPLAY and the Doom Token prices, Cobalt for a lost stage's EDIT TEAM,
--   Green for the last run's, Red for AUTO SELL, Slate for the AUCTION HOUSE's BACK and a skin that's EQUIPPED.
local function buttonColor(
	light: Color3,
	main: Color3,
	deep: Color3,
	slice: string,
	text: Color3?,
	tint: Color3?
): ButtonPalette
	return { top = light, mid = main, deep = deep, text = text or COLORS.White, slice = slice, tint = tint }
end

local BUTTONS = {
	Red = buttonColor(COLORS.CrimsonLight, COLORS.Crimson, COLORS.CrimsonDeep, SLICES.Buttons.Crimson),
	Green = buttonColor(COLORS.EmeraldLight, COLORS.Emerald, COLORS.EmeraldDeep, SLICES.Buttons.Emerald),
	Gold = buttonColor(COLORS.GoldLight, COLORS.Gold, COLORS.AmberDeep, SLICES.Buttons.Gold),
	Cobalt = buttonColor(COLORS.CobaltLight, COLORS.Cobalt, COLORS.CobaltDeep, SLICES.Buttons.Cobalt),
	Cyan = buttonColor(COLORS.CyanLight, COLORS.Cyan, COLORS.CyanDeep, SLICES.Buttons.Cyan),
	Purple = buttonColor(COLORS.PurpleLight, COLORS.Purple, COLORS.PurpleDeep, SLICES.Buttons.Purple),
	Slate = buttonColor(COLORS.SlateLight, COLORS.Slate, COLORS.SlateDeep, SLICES.Buttons.Slate, COLORS.OffWhite),
	Disabled = buttonColor(COLORS.SlateLight, COLORS.Slate, COLORS.SlateDeep, SLICES.Buttons.Slate, COLORS.Muted),
	-- An unchosen tab in the arena, whose screens are stone and bronze (Arena/ArenaTheme).
	Stone = buttonColor(
		Color3.fromRGB(156, 134, 118),
		Color3.fromRGB(120, 100, 92),
		Color3.fromRGB(62, 50, 52),
		SLICES.Buttons.Stone,
		Color3.fromRGB(246, 232, 208)
	),
	Orange = buttonColor(COLORS.AmberLight, COLORS.Amber, COLORS.AmberDeep, SLICES.Buttons.Ember),
	Black = buttonColor(
		COLORS.Slate,
		COLORS.SlateDeep,
		COLORS.Ink,
		SLICES.Buttons.Slate,
		COLORS.White,
		Color3.fromRGB(92, 88, 100)
	),
}

-- Picks the closest hand-pixelled 9-slice button sprite for any ButtonPalette without an explicit slice.
local function resolveButtonSlice(palette: ButtonPalette): string
	if palette.slice then
		return palette.slice
	end
	local h, s, _v = palette.mid:ToHSV()
	if s < 0.48 then
		return SLICES.Buttons.Slate
	end
	if h < 0.06 or h > 0.91 then
		return SLICES.Buttons.Crimson
	elseif h < 0.20 then
		return SLICES.Buttons.Gold
	elseif h < 0.45 then
		return SLICES.Buttons.Emerald
	elseif h < 0.58 then
		return SLICES.Buttons.Cyan
	elseif h < 0.70 then
		return SLICES.Buttons.Cobalt
	else
		return SLICES.Buttons.Purple
	end
end

local SuperheroTheme = {
	COLORS = COLORS,
	PALETTES = PALETTES,
	BUTTONS = BUTTONS,
	-- The sidebar tile sprites' 9-slice centre, for other things drawn on them (the PLAY cards).
	TILE_SLICE_CENTER = TILE_SLICE_CENTER,
}

-- A difficulty's button, `rank` 1 the easiest: green, orange or red when chosen, dark blue when it's open
-- and grey while it's locked.
function SuperheroTheme.difficultyButton(rank: number, chosen: boolean, open: boolean): ButtonPalette
	if chosen then
		return if rank <= 1 then BUTTONS.Green elseif rank == 2 then BUTTONS.Orange else BUTTONS.Red
	end
	return if open then BUTTONS.Cobalt else BUTTONS.Disabled
end

function SuperheroTheme.withCommas(value: number): string
	local text = tostring(math.floor(value + 0.5))
	local result = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (result:gsub("^,", ""))
end

-- A team's power where there's little room (the battle's HUD, a Story stage's card), or its text gets too
-- small to read: 1.02M from a million up, and with short also 614K from 100,000. Rounded down, so a power
-- just under a recommended one never looks the same as it.
function SuperheroTheme.powerText(power: number, short: boolean?): string
	if power >= 1e6 then
		return string.format("%.2fM", math.floor(power / 1e4) / 100)
	elseif short and power >= 1e5 then
		return `{math.floor(power / 1e3)}K`
	end
	return SuperheroTheme.withCommas(power)
end

function SuperheroTheme.gradient(parent: Instance, top: Color3, bottom: Color3, rotation: number?): UIGradient
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(top, bottom)
	grad.Rotation = rotation or 90
	grad.Parent = parent
	return grad
end

function SuperheroTheme.triGradient(parent: Instance, top: Color3, mid: Color3, bottom: Color3): UIGradient
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top),
		ColorSequenceKeypoint.new(0.42, mid),
		ColorSequenceKeypoint.new(1, bottom),
	})
	grad.Rotation = 90
	grad.Parent = parent
	return grad
end

-- Lightweight holographic shimmer registry for Secret (black/purple) & Divine (Challenger gold/blue)
-- multi-color rims, so top-tier borders feel alive without per-card RenderStepped connections.
local shimmerGradients: { [UIGradient]: { base: number, speed: number } } = {}
local shimmerConn: RBXScriptConnection? = nil

local function ensureShimmerLoop()
	if shimmerConn ~= nil then
		return
	end
	shimmerConn = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local anyLeft = false
		for grad, spec in shimmerGradients do
			if grad.Parent == nil then
				shimmerGradients[grad] = nil
			else
				anyLeft = true
				grad.Rotation = (spec.base + now * spec.speed) % 360
			end
		end
		if not anyLeft and shimmerConn then
			shimmerConn:Disconnect()
			shimmerConn = nil
		end
	end)
end

-- Stops holographic rotation on a rim gradient (e.g. when a card switches to a selected/locked state).
function SuperheroTheme.stopRarityShimmer(gradient: UIGradient)
	shimmerGradients[gradient] = nil
end

-- Max grade shares the rarity animation clock. Keep the gradient on the metal
-- behind the numerals for badges, or on the text itself for inline grade values.
local GRADE_SPECTRUM = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 58, 112)),
	ColorSequenceKeypoint.new(0.19, Color3.fromRGB(255, 206, 45)),
	ColorSequenceKeypoint.new(0.37, Color3.fromRGB(80, 255, 149)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(44, 229, 255)),
	ColorSequenceKeypoint.new(0.76, Color3.fromRGB(138, 97, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 67, 207)),
})

function SuperheroTheme.styleHeroGrade(target: GuiObject, grade: number, normal: Color3?)
	local maxed = grade >= SummonConfig.MAX_GRADE
	if target:IsA("TextLabel") then
		target.TextColor3 = if maxed then COLORS.White else normal or COLORS.White
	else
		target.BackgroundColor3 = if maxed then COLORS.White else normal or COLORS.Gold
	end
	local gradient = target:FindFirstChild("MaxGrade")
	if not maxed then
		if gradient and gradient:IsA("UIGradient") then
			SuperheroTheme.stopRarityShimmer(gradient)
			gradient:Destroy()
		end
	elseif not gradient then
		local shine = Instance.new("UIGradient")
		shine.Name = "MaxGrade"
		shine.Color = GRADE_SPECTRUM
		shine.Parent = target
		shimmerGradients[shine] = { base = 24, speed = 80 }
		ensureShimmerLoop()
	end
end

-- Divine's border: half gold, half blue, meeting in a short edge so neither washes the other out. Its
-- rims, its card trims and its tag's edge all use it (owner, 2026-12-28: "change divine borders to be
-- blue gold ish, right now its only gold").
local DIVINE_BORDER = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 176, 20)),
	ColorSequenceKeypoint.new(0.46, Color3.fromRGB(255, 226, 84)),
	ColorSequenceKeypoint.new(0.54, Color3.fromRGB(70, 214, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(28, 112, 255)),
})
-- Secret's: neon purple and pitch black.
local SECRET_BORDER = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(224, 68, 255)),
	ColorSequenceKeypoint.new(0.22, Color3.fromRGB(146, 26, 255)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(8, 4, 14)),
	ColorSequenceKeypoint.new(0.66, Color3.fromRGB(16, 6, 30)),
	ColorSequenceKeypoint.new(0.84, Color3.fromRGB(204, 48, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 4, 14)),
})

-- Limited's: the rainbow LIMITED has everywhere.
local LIMITED_BORDER = Rainbow.flow(0)

-- Applies a rarity's card rim gradient: high-contrast animated Pitch Black <-> Neon Purple for
-- Secret, Challenger Gold <-> Electric Blue for Divine, smooth bevel for others.
function SuperheroTheme.styleRarityRim(gradient: UIGradient, rarity: string)
	if rarity == "Secret" then
		gradient.Rotation = 45
		gradient.Color = SECRET_BORDER
		shimmerGradients[gradient] = { base = 45, speed = 42 }
		ensureShimmerLoop()
	elseif rarity == "Divine" then
		gradient.Rotation = 45
		gradient.Color = DIVINE_BORDER
		shimmerGradients[gradient] = { base = 45, speed = 52 }
		ensureShimmerLoop()
	elseif rarity == "Limited" then
		gradient.Rotation = 45
		gradient.Color = LIMITED_BORDER
		shimmerGradients[gradient] = { base = 45, speed = 60 }
		ensureShimmerLoop()
	else
		shimmerGradients[gradient] = nil
		local color = COLORS.Rarity[rarity] or COLORS.Steel
		gradient.Rotation = 90
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, color:Lerp(COLORS.White, 0.32)),
			ColorSequenceKeypoint.new(0.5, color),
			ColorSequenceKeypoint.new(1, color:Lerp(COLORS.Ink, 0.4)),
		})
	end
end

-- Lays the moving border of Secret (purple and black), Divine (blue and gold) or Limited (the rainbow) over a white stroke or a
-- colorless frame, or takes it off again for any other rarity. It turns with the rims, so a card's rim and
-- trim stay one border. Returns whether there is one.
function SuperheroTheme.movingBorder(target: UIStroke | ImageLabel, rarity: string?): boolean
	local moving = rarity == "Secret" or rarity == "Divine" or rarity == "Limited"
	local wanted = if moving then `{rarity}Border` else nil
	for _, child in target:GetChildren() do
		if child.Name == wanted then
			return true
		elseif child.Name == "SecretBorder" or child.Name == "DivineBorder" or child.Name == "LimitedBorder" then
			child:Destroy()
		end
	end
	if wanted == nil or rarity == nil then
		return false
	end
	local made = Instance.new("UIGradient")
	made.Name = wanted
	made.Parent = target
	SuperheroTheme.styleRarityRim(made, rarity)
	return true
end

-- Every outline in a rarity's color goes through here: Secret's and Divine's move (owner, 2026-12-30: "change
-- secret to animated purple black and divine to animated blue gold"). `plain` is the outline's color for any
-- other rarity, or for none (a picked tile): the rarity's own if it's left out.
function SuperheroTheme.rarityStroke(stroke: UIStroke, rarity: string?, plain: Color3?)
	if SuperheroTheme.movingBorder(stroke, rarity) then
		stroke.Color = COLORS.White
	else
		stroke.Color = plain or (rarity and COLORS.Rarity[rarity]) or COLORS.Steel
	end
end

-- Limited's plate: midnight, with the rainbow's light coming up in a corner.
local LIMITED_PLATE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(8, 8, 26)),
	ColorSequenceKeypoint.new(0.42, Color3.fromRGB(28, 18, 66)),
	ColorSequenceKeypoint.new(0.66, Color3.fromRGB(150, 40, 118)),
	ColorSequenceKeypoint.new(0.85, Color3.fromRGB(226, 128, 54)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(94, 214, 130)),
})

-- Applies a bold dual-tone inner card plate backdrop: Pitch Black <-> Blazing Electric Purple for
-- Secret, Radiant Challenger Gold <-> Celestial Sapphire Blue for Divine, standard plate for others.
function SuperheroTheme.styleRarityPlate(gradient: UIGradient, rarity: string)
	if rarity == "Secret" then
		gradient.Rotation = 135
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(6, 3, 12)),
			ColorSequenceKeypoint.new(0.46, Color3.fromRGB(16, 6, 30)),
			ColorSequenceKeypoint.new(0.78, Color3.fromRGB(78, 16, 148)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(164, 34, 246)),
		})
	elseif rarity == "Divine" then
		gradient.Rotation = 135
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(218, 158, 26)),
			ColorSequenceKeypoint.new(0.30, Color3.fromRGB(116, 78, 18)),
			ColorSequenceKeypoint.new(0.56, Color3.fromRGB(22, 66, 164)),
			ColorSequenceKeypoint.new(0.84, Color3.fromRGB(30, 132, 244)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(68, 218, 255)),
		})
	elseif rarity == "Limited" then
		gradient.Rotation = 135
		gradient.Color = LIMITED_PLATE
	else
		gradient.Rotation = 90
		gradient.Color = ColorSequence.new(COLORS.PlateTop, COLORS.Inset)
	end
end

-- Kept for call sites that only read a ColorSequence directly.
function SuperheroTheme.rarityPlateSequence(rarity: string): ColorSequence
	if rarity == "Secret" then
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(6, 3, 12)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(20, 6, 36)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(156, 32, 242)),
		})
	elseif rarity == "Divine" then
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(218, 158, 26)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(24, 72, 174)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(68, 218, 255)),
		})
	elseif rarity == "Limited" then
		return LIMITED_PLATE
	end
	return ColorSequence.new(COLORS.PlateTop, COLORS.Inset)
end

-- Styles a card/stage inner rarity glow Frame with true dual-tone gradients for Secret & Divine so
-- the glow reinforces BOTH colors instead of washing the card in a single flat tint.
function SuperheroTheme.styleRarityGlow(glow: Frame, rarity: string, owned: boolean?)
	local grad = glow:FindFirstChildOfClass("UIGradient")
	if grad == nil then
		grad = Instance.new("UIGradient")
		grad.Parent = glow
	end
	if owned == false then
		glow.BackgroundColor3 = COLORS.SlateDeep
		glow.BackgroundTransparency = 0.85
		grad.Rotation = 90
		grad.Color = ColorSequence.new(COLORS.White)
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.92),
			NumberSequenceKeypoint.new(0.75, 0.4),
			NumberSequenceKeypoint.new(1, 0.12),
		})
		return
	end
	if rarity == "Secret" then
		glow.BackgroundColor3 = COLORS.White
		glow.BackgroundTransparency = 0.36
		grad.Rotation = 135
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(6, 2, 12)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(22, 6, 40)),
			ColorSequenceKeypoint.new(0.78, Color3.fromRGB(186, 40, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(234, 118, 255)),
		})
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.38),
			NumberSequenceKeypoint.new(0.48, 0.72),
			NumberSequenceKeypoint.new(1, 0.16),
		})
	elseif rarity == "Divine" then
		glow.BackgroundColor3 = COLORS.White
		glow.BackgroundTransparency = 0.34
		grad.Rotation = 135
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 224, 68)),
			ColorSequenceKeypoint.new(0.35, Color3.fromRGB(246, 174, 24)),
			ColorSequenceKeypoint.new(0.65, Color3.fromRGB(48, 212, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(36, 134, 255)),
		})
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.22),
			NumberSequenceKeypoint.new(0.5, 0.76),
			NumberSequenceKeypoint.new(1, 0.18),
		})
	elseif rarity == "Limited" then
		glow.BackgroundColor3 = COLORS.White
		glow.BackgroundTransparency = 0.36
		grad.Rotation = 135
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 92, 150)),
			ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 194, 72)),
			ColorSequenceKeypoint.new(0.65, Color3.fromRGB(86, 236, 162)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(84, 176, 255)),
		})
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.3),
			NumberSequenceKeypoint.new(0.5, 0.78),
			NumberSequenceKeypoint.new(1, 0.2),
		})
	else
		glow.BackgroundColor3 = COLORS.Rarity[rarity] or COLORS.Steel
		glow.BackgroundTransparency = 0.62
		grad.Rotation = 90
		grad.Color = ColorSequence.new(COLORS.White)
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.92),
			NumberSequenceKeypoint.new(0.75, 0.4),
			NumberSequenceKeypoint.new(1, 0.12),
		})
	end
end

-- Builds a proper layered RarityBadge (gradient-filled Frame behind crisp white ink-stroked text)
-- so Secret (black/purple) and Divine (Challenger gold/blue) display true multi-color pills.
function SuperheroTheme.rarityBadge(options: {
	name: string,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	cornerPixels: number?,
	strokeThickness: number?,
	textStrokeThickness: number?,
	zIndex: number?,
}): RarityBadge
	local z = options.zIndex or 7
	local root = Instance.new("Frame")
	root.Name = options.name
	root.BackgroundColor3 = COLORS.White
	root.BorderSizePixel = 0
	root.Position = options.position
	root.Size = options.size
	root.ZIndex = z
	root.Parent = options.parent
	SuperheroTheme.corner(root, options.cornerPixels or 3)
	local gradient = SuperheroTheme.gradient(root, COLORS.Cobalt, COLORS.CobaltDeep, 90)
	local stroke = SuperheroTheme.stroke(root, COLORS.Ink, options.strokeThickness or 1.6)

	local label = SuperheroTheme.text(
		"Label",
		"RARE",
		COLORS.White,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		root,
		{ strokeThickness = options.textStrokeThickness or 1.8, zIndex = z + 1 }
	)

	return {
		root = root,
		gradient = gradient,
		stroke = stroke,
		label = label,
	}
end

-- Updates a layered RarityBadge for `rarity` (true bold two-tone gradient for Secret & Divine, the rainbow for a
-- Limited hero).
function SuperheroTheme.setRarityBadge(badge: RarityBadge, rarity: string)
	badge.label.Text = string.upper(rarity)
	SuperheroTheme.rarityStroke(badge.stroke, rarity, COLORS.Ink)
	if rarity == "Secret" then
		badge.gradient.Rotation = 25
		badge.gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(8, 4, 14)),
			ColorSequenceKeypoint.new(0.36, Color3.fromRGB(22, 8, 40)),
			ColorSequenceKeypoint.new(0.58, Color3.fromRGB(168, 36, 248)),
			ColorSequenceKeypoint.new(0.84, Color3.fromRGB(218, 78, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 6, 28)),
		})
		badge.label.TextColor3 = COLORS.White
	elseif rarity == "Divine" then
		badge.gradient.Rotation = 25
		badge.gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 224, 68)),
			ColorSequenceKeypoint.new(0.34, Color3.fromRGB(246, 174, 22)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(238, 252, 255)),
			ColorSequenceKeypoint.new(0.64, Color3.fromRGB(48, 214, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 108, 246)),
		})
		badge.label.TextColor3 = COLORS.White
	elseif rarity == "Limited" then
		badge.gradient.Rotation = 15
		badge.gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(226, 46, 98)),
			ColorSequenceKeypoint.new(0.27, Color3.fromRGB(228, 132, 26)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(44, 164, 88)),
			ColorSequenceKeypoint.new(0.75, Color3.fromRGB(28, 122, 222)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(146, 58, 220)),
		})
		badge.label.TextColor3 = COLORS.White
	else
		local color = COLORS.Rarity[rarity] or COLORS.Steel
		badge.gradient.Rotation = 90
		badge.gradient.Color = ColorSequence.new(color:Lerp(COLORS.White, 0.16), color:Lerp(COLORS.Ink, 0.22))
		badge.label.TextColor3 = COLORS.White
	end
end

function SuperheroTheme.stroke(
	parent: Instance,
	color: Color3,
	thickness: number,
	mode: Enum.ApplyStrokeMode?
): UIStroke
	local made = Instance.new("UIStroke")
	made.Color = color
	made.Thickness = thickness
	made.ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border
	made.LineJoinMode = Enum.LineJoinMode.Miter
	made.Parent = parent
	return made
end

function SuperheroTheme.corner(parent: Instance, pixels: number)
	local made = Instance.new("UICorner")
	made.CornerRadius = UDim.new(0, pixels)
	made.Parent = parent
end

function SuperheroTheme.text(
	name: string,
	content: string,
	color: Color3,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	options: {
		align: Enum.TextXAlignment?,
		font: Enum.Font?,
		strokeThickness: number?,
		strokeColor: Color3?,
		zIndex: number?,
	}?
): TextLabel
	local opts = options or {}
	local made = Instance.new("TextLabel")
	made.Name = name
	made.BackgroundTransparency = 1
	made.Font = opts.font or Enum.Font.Arcade
	made.Text = content
	made.TextScaled = true
	made.TextColor3 = color
	made.TextXAlignment = opts.align or Enum.TextXAlignment.Center
	made.TextYAlignment = Enum.TextYAlignment.Center
	made.Position = position
	made.Size = size
	made.ZIndex = opts.zIndex or 2
	made.Parent = parent

	local thickness = if opts.strokeThickness ~= nil then opts.strokeThickness else 2
	if thickness > 0 then
		local outline = Instance.new("UIStroke")
		outline.Color = opts.strokeColor or COLORS.Ink
		outline.Thickness = thickness
		outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		outline.LineJoinMode = Enum.LineJoinMode.Round
		outline.Parent = made
	end
	return made
end

-- Keeps a wrapped label as tall as its text. AutomaticSize doesn't: when a label's text is swapped for a
-- longer one it can keep the old height, and the last line isn't drawn.
function SuperheroTheme.growToText(label: TextLabel)
	label.AutomaticSize = Enum.AutomaticSize.None
	local function update()
		local scale = 1
		local node: Instance? = label
		while node do
			local zoom = node:FindFirstChildOfClass("UIScale")
			if zoom then
				scale *= zoom.Scale
			end
			node = node.Parent
		end
		local width = label.AbsoluteSize.X / math.max(scale, 0.01) - 1
		if width <= 1 then
			return
		end
		local room = Vector2.new(width, 1e5)
		local height = math.ceil(TextService:GetTextSize(label.ContentText, label.TextSize, label.Font, room).Y)
		if label.Size.Y.Offset ~= height then
			label.Size = UDim2.new(label.Size.X, UDim.new(0, height))
		end
	end
	for _, property in { "Text", "TextSize", "AbsoluteSize" } do
		label:GetPropertyChangedSignal(property):Connect(update)
	end
	update()
end

function SuperheroTheme.icon(
	name: string,
	image: string,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	square: boolean?
): ImageLabel
	local made = Instance.new("ImageLabel")
	made.Name = name
	made.BackgroundTransparency = 1
	made.Image = image
	made.ResampleMode = Enum.ResamplerMode.Pixelated
	made.ScaleType = Enum.ScaleType.Fit
	made.Position = position
	made.Size = size
	made.Parent = parent
	if square ~= false then
		local aspect = Instance.new("UIAspectRatioConstraint")
		aspect.AspectRatio = 1
		aspect.Parent = made
	end
	return made
end

function SuperheroTheme.addHalftoneStrip(parent: Instance, columns: number, atBottom: boolean, transparency: number?)
	local strip = Instance.new("Frame")
	strip.Name = "Halftone"
	strip.BackgroundTransparency = 1
	strip.Position = if atBottom then UDim2.fromScale(0, 0.72) else UDim2.fromScale(0, 0)
	strip.Size = UDim2.fromScale(1, 0.28)
	strip.ClipsDescendants = true
	strip.ZIndex = 1
	strip.Parent = parent

	local dotAlpha = transparency or 0.84
	for col = 0, columns - 1 do
		local dot = Instance.new("Frame")
		dot.Name = "Dot"
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale((col + 0.5) / columns, 0.55)
		dot.Size = UDim2.fromOffset(3, 3)
		dot.BackgroundColor3 = COLORS.White
		dot.BackgroundTransparency = dotAlpha
		dot.BorderSizePixel = 0
		dot.Parent = strip
	end
end

-- Multi-layered Comic-Tech Arcade panel with metallic bevel rim, ink border, and pixel corner rivets.
function SuperheroTheme.panel(options: {
	name: string,
	position: UDim2,
	size: UDim2,
	anchor: Vector2?,
	parent: Instance,
	rimLight: Color3?,
	rimMid: Color3?,
	rimDeep: Color3?,
	bodyTop: Color3?,
	bodyBottom: Color3?,
	rimPixels: number?,
	rivets: boolean?,
	halftone: boolean?,
	zIndex: number?,
}): Panel
	local root = Instance.new("Frame")
	root.Name = options.name
	root.BackgroundTransparency = 1
	root.Position = options.position
	root.Size = options.size
	root.AnchorPoint = options.anchor or Vector2.zero
	root.ZIndex = options.zIndex or 2
	root.Parent = options.parent

	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BackgroundColor3 = COLORS.Ink
	shadow.BackgroundTransparency = 0.35
	shadow.BorderSizePixel = 0
	shadow.Position = UDim2.fromOffset(3, 4)
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.ZIndex = 1
	shadow.Parent = root

	local rim = Instance.new("Frame")
	rim.Name = "Rim"
	rim.BackgroundColor3 = COLORS.White
	rim.BorderSizePixel = 0
	rim.Size = UDim2.fromScale(1, 1)
	rim.ZIndex = 2
	rim.Parent = root
	local rimGradient = SuperheroTheme.triGradient(
		rim,
		options.rimLight or COLORS.GoldLight,
		options.rimMid or COLORS.Gold,
		options.rimDeep or COLORS.GoldDeep
	)
	local rimStroke = SuperheroTheme.stroke(rim, COLORS.Ink, 2)

	local inset = options.rimPixels or 4
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundColor3 = COLORS.White
	body.BorderSizePixel = 0
	body.Position = UDim2.fromOffset(inset, inset)
	body.Size = UDim2.new(1, -inset * 2, 1, -inset * 2)
	body.ClipsDescendants = true
	body.ZIndex = 3
	body.Parent = rim
	SuperheroTheme.gradient(body, options.bodyTop or COLORS.NavyTop, options.bodyBottom or COLORS.NavyBottom, 90)
	SuperheroTheme.stroke(body, COLORS.Ink, 1.5)

	local gleam = Instance.new("Frame")
	gleam.Name = "Gleam"
	gleam.BackgroundColor3 = COLORS.White
	gleam.BackgroundTransparency = 0.84
	gleam.BorderSizePixel = 0
	gleam.Size = UDim2.new(1, 0, 0, 2)
	gleam.ZIndex = 4
	gleam.Parent = body

	if options.halftone then
		SuperheroTheme.addHalftoneStrip(body, 14, true, 0.9)
	end

	local rivets: { Frame } = {}
	if options.rivets then
		local corners = {
			{ pos = UDim2.fromOffset(4, 4), anchor = Vector2.new(0, 0) },
			{ pos = UDim2.new(1, -4, 0, 4), anchor = Vector2.new(1, 0) },
			{ pos = UDim2.new(0, 4, 1, -4), anchor = Vector2.new(0, 1) },
			{ pos = UDim2.new(1, -4, 1, -4), anchor = Vector2.new(1, 1) },
		}
		for idx, c in corners do
			local rivet = Instance.new("Frame")
			rivet.Name = `Rivet{idx}`
			rivet.AnchorPoint = c.anchor
			rivet.Position = c.pos
			rivet.Size = UDim2.fromOffset(3, 3)
			rivet.BackgroundColor3 = options.rimLight or COLORS.GoldLight
			rivet.BorderSizePixel = 0
			rivet.ZIndex = 6
			rivet.Parent = body
			table.insert(rivets, rivet)
		end
	end

	return {
		root = root,
		shadow = shadow,
		rim = rim,
		rimGradient = rimGradient,
		rimStroke = rimStroke,
		body = body,
		rivets = rivets,
	}
end

-- True 16-bit 9-slice pixel-art arcade button (stepped chamfered pixel corners, crisp 1px ink outline,
-- stepped 2-band shading, and baked 3D bottom lip — zero smooth UICorner rectangles!).
function SuperheroTheme.arcadeButton(options: {
	name: string,
	text: string,
	position: UDim2,
	size: UDim2,
	anchor: Vector2?,
	parent: Instance,
	palette: ButtonPalette,
	icon: string?,
	zIndex: number?,
}): ArcadeButton
	local root = Instance.new("TextButton")
	root.Name = options.name
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.Position = options.position
	root.Size = options.size
	root.AnchorPoint = options.anchor or Vector2.zero
	root.ZIndex = options.zIndex or 3
	root.Parent = options.parent

	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BackgroundColor3 = COLORS.Ink
	shadow.BackgroundTransparency = 0.45
	shadow.BorderSizePixel = 0
	shadow.Position = UDim2.fromOffset(2, 3)
	shadow.Size = UDim2.new(1, -2, 1, -2)
	shadow.ZIndex = 1
	shadow.Parent = root

	local face = Instance.new("ImageLabel")
	face.Name = "Face"
	face.BackgroundTransparency = 1
	face.Image = resolveButtonSlice(options.palette)
	face.ResampleMode = Enum.ResamplerMode.Pixelated
	face.ScaleType = Enum.ScaleType.Slice
	face.SliceCenter = BTN_SLICE_CENTER
	face.SliceScale = 0.65
	face.Size = UDim2.fromScale(1, 1)
	face.ZIndex = 2
	face.Parent = root

	local iconImg: ImageLabel? = nil
	local textPos = UDim2.fromScale(0.08, 0.12)
	local textSize = UDim2.fromScale(0.84, 0.64)
	local textAlign = Enum.TextXAlignment.Center

	if options.icon then
		local img = SuperheroTheme.icon(
			"Icon",
			options.icon,
			UDim2.fromScale(0.11, 0.44),
			UDim2.fromScale(0.24, 0.58),
			face,
			true
		)
		img.AnchorPoint = Vector2.new(0, 0.5)
		img.ZIndex = 4
		iconImg = img
		textPos = UDim2.fromScale(0.35, 0.12)
		textSize = UDim2.fromScale(0.58, 0.64)
		textAlign = Enum.TextXAlignment.Center
	end

	local label =
		SuperheroTheme.text("Label", options.text, options.palette.text or COLORS.White, textPos, textSize, face, {
			align = textAlign,
			strokeThickness = 2,
			zIndex = 4,
		})

	-- Crisp hover & press response
	local hoverTint = Color3.fromRGB(255, 255, 255)
	local restTint = Color3.fromRGB(242, 242, 248)
	local downTint = Color3.fromRGB(212, 212, 224)
	-- The palette's own tint goes over whichever of the three shows.
	local tint, shown = options.palette.tint or COLORS.White, restTint
	local function shade(color: Color3)
		shown = color
		face.ImageColor3 = Color3.new(color.R * tint.R, color.G * tint.G, color.B * tint.B)
	end
	shade(restTint)

	root.MouseEnter:Connect(function()
		shade(hoverTint)
		SoundPlayer.play("ui_hover")
	end)
	root.MouseLeave:Connect(function()
		shade(restTint)
		face.Position = UDim2.fromOffset(0, 0)
	end)
	root.MouseButton1Down:Connect(function()
		shade(downTint)
		face.Position = UDim2.fromOffset(0, 2)
	end)
	root.MouseButton1Up:Connect(function()
		shade(hoverTint)
		face.Position = UDim2.fromOffset(0, 0)
	end)

	local function setPalette(palette: ButtonPalette)
		face.Image = resolveButtonSlice(palette)
		-- Only when it changes: some menus dim a button's face themselves.
		local newTint = palette.tint or COLORS.White
		if newTint ~= tint then
			tint = newTint
			shade(shown)
		end
		label.TextColor3 = palette.text or COLORS.White
	end

	return {
		root = root,
		shadow = shadow,
		face = face,
		label = label,
		icon = iconImg,
		setPalette = setPalette,
		setText = function(text: string)
			label.Text = text
		end,
		-- "" hides the icon and gives the text the button's full width again.
		setIcon = function(image: string)
			if iconImg then
				iconImg.Image = image
				iconImg.Visible = image ~= ""
				label.Position = if image ~= "" then textPos else UDim2.fromScale(0.08, 0.12)
				label.Size = if image ~= "" then textSize else UDim2.fromScale(0.84, 0.64)
			end
		end,
	}
end

-- A square arcade button with an icon and no words (the HUD's SETTINGS and STATS). Its owner places it.
function SuperheroTheme.iconButton(options: {
	name: string,
	icon: string,
	parent: Instance,
	palette: ButtonPalette,
	zIndex: number?,
}): ArcadeButton
	local button = SuperheroTheme.arcadeButton({
		name = options.name,
		text = "",
		position = UDim2.new(),
		size = UDim2.fromOffset(1, 1),
		parent = options.parent,
		palette = options.palette,
		icon = options.icon,
		zIndex = options.zIndex,
	})
	button.label.Visible = false
	if button.icon then
		button.icon.AnchorPoint = Vector2.new(0.5, 0.5)
		button.icon.Position = UDim2.fromScale(0.5, 0.46)
		button.icon.Size = UDim2.fromScale(0.68, 0.68)
	end
	return button
end

-- True 16-bit 9-slice pixel-art left-rail navigation tile (PLAY, HEROES):
-- stepped pixel tile sprite + crisp high-detail 16-bit emblem + dark bottom label bar
-- + true pixel-art circular notification badge (zero black-corner clipping artifacts!).
-- Rail tiles shorter than this (phones) get a bigger label.
local SMALL_TILE = 60

function SuperheroTheme.sidebarTile(options: {
	name: string,
	text: string,
	icon: string,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	palette: ButtonPalette,
	zIndex: number?,
}): SidebarTile
	local root = Instance.new("TextButton")
	root.Name = options.name
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.Position = options.position
	root.Size = options.size
	root.ZIndex = options.zIndex or 4
	root.Parent = options.parent

	-- Compact offset pixel drop shadow
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.BackgroundColor3 = COLORS.Ink
	shadow.BackgroundTransparency = 0.48
	shadow.BorderSizePixel = 0
	shadow.Position = UDim2.fromOffset(2, 2)
	shadow.Size = UDim2.new(1, -1, 1, -1)
	shadow.ZIndex = 1
	shadow.Parent = root

	-- Hand-pixelled 9-slice sidebar tile housing (slimmer border so the motive fills more of the tile)
	local face = Instance.new("ImageLabel")
	face.Name = "Face"
	face.BackgroundTransparency = 1
	face.Image = options.palette.slice or SLICES.Tiles.Cobalt
	face.ResampleMode = Enum.ResamplerMode.Pixelated
	face.ScaleType = Enum.ScaleType.Slice
	face.SliceCenter = TILE_SLICE_CENTER
	face.SliceScale = 0.50
	face.Size = UDim2.fromScale(1, 1)
	face.ZIndex = 2
	face.Parent = root

	-- Compact dark ink label bar tucked low near the bottom edge so the motive utilizes the full upper face
	local ribbon = Instance.new("Frame")
	ribbon.Name = "Ribbon"
	ribbon.BackgroundColor3 = COLORS.Ink
	ribbon.BackgroundTransparency = 0.28
	ribbon.BorderSizePixel = 0
	ribbon.Position = UDim2.fromScale(0.07, 0.73)
	ribbon.Size = UDim2.fromScale(0.86, 0.16)
	ribbon.ZIndex = 4
	ribbon.Parent = face

	-- High-detail 16-bit emblem filling the full upper window above the dark label bar
	local iconShadow = SuperheroTheme.icon(
		"IconShadow",
		options.icon,
		UDim2.new(0.5, 1, 0.39, 2),
		UDim2.fromScale(0.88, 0.66),
		face,
		true
	)
	iconShadow.AnchorPoint = Vector2.new(0.5, 0.5)
	iconShadow.ImageColor3 = COLORS.Ink
	iconShadow.ImageTransparency = 0.50
	iconShadow.ZIndex = 5

	local icon =
		SuperheroTheme.icon("Icon", options.icon, UDim2.fromScale(0.5, 0.39), UDim2.fromScale(0.88, 0.66), face, true)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.ZIndex = 6

	-- Compact stroked label centered inside the dark bottom ribbon
	local label = SuperheroTheme.text(
		"Label",
		options.text,
		options.palette.text or COLORS.White,
		UDim2.fromScale(0.06, 0.08),
		UDim2.fromScale(0.88, 0.84),
		ribbon,
		{ strokeThickness = 1.4, zIndex = 7 }
	)

	-- On a phone the tile is about 40 pixels tall and the label came out 5 high (PLAY read as DLAY), so
	-- there the bar is taller, the label fills it and the picture gives up a little room.
	local function fit()
		local height = root.AbsoluteSize.Y
		if height <= 0 then
			return
		end
		local small = height < SMALL_TILE
		ribbon.Position = if small then UDim2.fromScale(0.03, 0.68) else UDim2.fromScale(0.07, 0.73)
		ribbon.Size = if small then UDim2.fromScale(0.94, 0.27) else UDim2.fromScale(0.86, 0.16)
		label.Position = if small then UDim2.new() else UDim2.fromScale(0.06, 0.08)
		label.Size = if small then UDim2.fromScale(1, 1) else UDim2.fromScale(0.88, 0.84)
		local iconY = if small then 0.36 else 0.39
		local iconSize = if small then UDim2.fromScale(0.84, 0.6) else UDim2.fromScale(0.88, 0.66)
		icon.Position, icon.Size = UDim2.fromScale(0.5, iconY), iconSize
		iconShadow.Position, iconShadow.Size = UDim2.new(0.5, 1, iconY, 2), iconSize
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	-- True pixel-art red notification sphere (zero UICorner artifacts!)
	local notifyDot = SuperheroTheme.icon(
		"NotifyDot",
		UiIcons.NotifyBadge,
		UDim2.new(1, -1, 0, 1),
		UDim2.fromOffset(15, 15),
		root,
		true
	)
	notifyDot.AnchorPoint = Vector2.new(0.5, 0.5)
	notifyDot.Visible = false
	notifyDot.ZIndex = 10

	local scale = Instance.new("UIScale")
	scale.Parent = root

	local isActive = false
	local function applyTint(hovered: boolean)
		if hovered then
			face.ImageColor3 = COLORS.White
		elseif isActive then
			face.ImageColor3 = Color3.fromRGB(252, 250, 245)
		else
			face.ImageColor3 = Color3.fromRGB(234, 236, 246)
		end
	end
	applyTint(false)

	root.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Scale = 1.06 }):Play()
		applyTint(true)
		SoundPlayer.play("ui_hover")
	end)
	root.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
		applyTint(false)
		face.Position = UDim2.fromOffset(0, 0)
	end)
	root.MouseButton1Down:Connect(function()
		face.Position = UDim2.fromOffset(0, 2)
	end)
	root.MouseButton1Up:Connect(function()
		face.Position = UDim2.fromOffset(0, 0)
	end)

	return {
		root = root,
		face = face,
		icon = icon,
		iconShadow = iconShadow,
		label = label,
		notifyDot = notifyDot,
		setNotify = function(visible: boolean)
			notifyDot.Visible = visible
		end,
		setActive = function(active: boolean)
			isActive = active
			applyTint(false)
		end,
	}
end

-- Recessed pixel-beveled meter bar (HP, XP, Energy, Boss HP) with optional live text overlay.
function SuperheroTheme.meter(options: {
	name: string,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	fillLight: Color3,
	fillMain: Color3,
	text: string?,
	zIndex: number?,
}): Meter
	local track = Instance.new("Frame")
	track.Name = options.name
	track.BackgroundColor3 = COLORS.Track
	track.BorderSizePixel = 0
	track.Position = options.position
	track.Size = options.size
	track.ClipsDescendants = true
	track.ZIndex = options.zIndex or 4
	track.Parent = options.parent
	SuperheroTheme.stroke(track, COLORS.Ink, 1.8)

	local innerShade = Instance.new("Frame")
	innerShade.Name = "InnerShade"
	innerShade.BackgroundColor3 = COLORS.Ink
	innerShade.BackgroundTransparency = 0.5
	innerShade.BorderSizePixel = 0
	innerShade.Size = UDim2.new(1, 0, 0, 2)
	innerShade.ZIndex = 1
	innerShade.Parent = track

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = COLORS.White
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.ZIndex = 2
	fill.Parent = track
	local fillGradient = SuperheroTheme.gradient(fill, options.fillLight, options.fillMain, 90)

	local gleam = Instance.new("Frame")
	gleam.Name = "Gleam"
	gleam.BackgroundColor3 = COLORS.White
	gleam.BackgroundTransparency = 0.58
	gleam.BorderSizePixel = 0
	gleam.Size = UDim2.fromScale(1, 0.28)
	gleam.ZIndex = 3
	gleam.Parent = fill

	local textLabel: TextLabel? = nil
	if options.text ~= nil then
		textLabel = SuperheroTheme.text(
			"Text",
			options.text,
			COLORS.White,
			UDim2.fromScale(0.06, 0.12),
			UDim2.fromScale(0.88, 0.76),
			track,
			{ strokeThickness = 1.6, zIndex = 5 }
		)
	end

	return {
		track = track,
		fill = fill,
		fillGradient = fillGradient,
		gleam = gleam,
		label = textLabel,
		setFillColor = function(light: Color3, main: Color3)
			fillGradient.Color = ColorSequence.new(light, main)
		end,
		setValue = function(ratio: number, duration: number?)
			local clamped = math.clamp(ratio, 0, 1)
			local targetSize = UDim2.fromScale(clamped, 1)
			if duration and duration > 0 then
				TweenService:Create(fill, TweenInfo.new(duration, Enum.EasingStyle.Quad), { Size = targetSize }):Play()
			else
				fill.Size = targetSize
			end
		end,
	}
end

-- Mobile-first side-mounted 16-bit sky-blue "<" back tab button, mounted vertically centered
-- on the left edge of a menu (clear of Roblox's top-left CoreGui controls and thumb-reachable).
function SuperheroTheme.sideBackButton(options: {
	name: string?,
	position: UDim2?,
	size: UDim2?,
	anchor: Vector2?,
	parent: Instance,
	zIndex: number?,
}): ArcadeButton
	local button = SuperheroTheme.arcadeButton({
		name = options.name or "BackButton",
		text = "<",
		position = options.position or UDim2.fromScale(0.004, 0.5),
		size = options.size or UDim2.fromScale(0.046, 0.112),
		anchor = options.anchor or Vector2.new(0, 0.5),
		parent = options.parent,
		palette = {
			top = COLORS.CyanLight,
			mid = COLORS.Cyan,
			deep = COLORS.CyanDeep,
			text = COLORS.White,
			slice = SLICES.Buttons.Cyan,
		},
		zIndex = options.zIndex or 12,
	})
	button.face.SliceScale = 0.55
	button.label.Position = UDim2.fromScale(0.12, 0.10)
	button.label.Size = UDim2.fromScale(0.76, 0.66)
	local stroke = button.label:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = 2.8
	end
	return button
end

-- Framed Comic-Tech modal window with extruded golden top-center title plaque,
-- corner-mounted chunky crimson 9-slice X close button, and optional left-edge "<" back tab.
function SuperheroTheme.modal(options: {
	name: string,
	title: string,
	parent: Instance,
	size: UDim2?,
	showBack: boolean?,
}): Modal
	local shade = Instance.new("TextButton")
	shade.Name = options.name
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = COLORS.Ink
	shade.BackgroundTransparency = 0.36
	shade.BorderSizePixel = 0
	shade.AnchorPoint = Vector2.new(0.5, 0.5)
	shade.Position = UDim2.fromScale(0.5, 0.5)
	shade.Size = UDim2.fromScale(3, 3)
	shade.Visible = false
	shade.ZIndex = 1
	shade.Parent = options.parent

	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromScale(1 / 3, 1 / 3)
	stage.ZIndex = 2
	stage.Parent = shade

	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.545)
	holder.Size = options.size or UDim2.fromScale(0.86, 0.84)
	holder.Active = true
	holder.ZIndex = 2
	holder.Parent = stage

	local panelScale = Instance.new("UIScale")
	panelScale.Parent = holder

	-- Catches taps on the window's empty spots, which would otherwise fall through to the shade
	-- behind it and close the menu (frames don't stop taps; only buttons do). Under everything else
	-- in the window, so its own buttons still get their taps.
	local catcher = Instance.new("TextButton")
	catcher.Name = "TapCatcher"
	catcher.Text = ""
	catcher.AutoButtonColor = false
	catcher.BackgroundTransparency = 1
	catcher.Size = UDim2.fromScale(1, 1)
	catcher.ZIndex = 1
	catcher.Parent = holder

	local panel = SuperheroTheme.panel({
		name = "Panel",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		parent = holder,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		bodyTop = Color3.fromRGB(24, 34, 66),
		bodyBottom = Color3.fromRGB(12, 18, 38),
		rimPixels = 4,
		rivets = true,
		halftone = true,
		zIndex = 2,
	})
	panel.root.Active = true

	-- Extruded golden 9-slice comic title plaque centered across the top border
	local plaque = Instance.new("ImageLabel")
	plaque.Name = "TitlePlaque"
	plaque.AnchorPoint = Vector2.new(0.5, 0.5)
	plaque.Position = UDim2.fromScale(0.5, 0.0)
	plaque.Size = UDim2.fromScale(0.36, 0.098)
	plaque.BackgroundTransparency = 1
	plaque.Image = SLICES.Buttons.Gold
	plaque.ResampleMode = Enum.ResamplerMode.Pixelated
	plaque.ScaleType = Enum.ScaleType.Slice
	plaque.SliceCenter = BTN_SLICE_CENTER
	plaque.SliceScale = 0.65
	plaque.ZIndex = 10
	plaque.Parent = holder

	local titleLabel = SuperheroTheme.text(
		"Title",
		options.title,
		COLORS.White,
		UDim2.fromScale(0.06, 0.10),
		UDim2.fromScale(0.88, 0.68),
		plaque,
		{ strokeThickness = 2.6, zIndex = 12 }
	)

	-- Corner-mounted chunky crimson 9-slice X close button
	local closeButton = SuperheroTheme.arcadeButton({
		name = "Close",
		text = "X",
		position = UDim2.fromScale(1.008, -0.014),
		size = UDim2.fromScale(0.066, 0.105),
		anchor = Vector2.new(1, 0),
		parent = holder,
		palette = {
			top = Color3.fromRGB(255, 110, 116),
			mid = COLORS.Crimson,
			deep = COLORS.CrimsonDeep,
			text = COLORS.White,
			slice = SLICES.Buttons.Crimson,
		},
		zIndex = 12,
	})
	local closeAspect = Instance.new("UIAspectRatioConstraint")
	closeAspect.AspectRatio = 1
	closeAspect.Parent = closeButton.root

	local backButton: ArcadeButton? = nil
	if options.showBack then
		backButton = SuperheroTheme.sideBackButton({
			name = "Back",
			position = UDim2.fromScale(-0.008, 0.5),
			size = UDim2.fromScale(0.052, 0.132),
			anchor = Vector2.new(0.5, 0.5),
			parent = holder,
			zIndex = 12,
		})
	end

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Position = UDim2.fromScale(0.02, 0.065)
	content.Size = UDim2.fromScale(0.96, 0.91)
	content.ZIndex = 5
	content.Parent = panel.body

	return {
		shade = shade,
		panel = panel,
		panelScale = panelScale,
		titleLabel = titleLabel,
		closeButton = closeButton,
		backButton = backButton,
		content = content,
	}
end

-- Shared card finish. Keep the existing rarity fill, animated rim and selection
-- stroke. All lighting sits behind the sprite and uses the grid's own scale.
local function cardImage(parent: Instance, name: string, asset: string, layer: number): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = name
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.Image = asset
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.ZIndex = layer
	image.Parent = parent
	return image
end

local function cardLayer(parent: Instance, name: string, layer: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundColor3 = COLORS.White
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = layer
	frame.Parent = parent
	return frame
end

type CardLayout = "Item" | "Team" | "Hero" | "Index" | "Preview"
local cardDivider: { [string]: number } = { Index = 0.45, Item = 0.779, Team = 0.75, Hero = 0.82, Preview = 0.9 }

-- Hero card trim also fits larger panels without stretching its pixel corners. A parent that
-- already has one (MoreKit.plate makes one) gets it back restyled rather than a second.
function SuperheroTheme.cardBevel(parent: Instance, asset: string, z: number, scale: number): ImageLabel
	local found = parent:FindFirstChild("Bevel")
	local trim = if found and found:IsA("ImageLabel") then found else cardImage(parent, "Bevel", asset, z)
	trim.Image = asset
	trim.ZIndex = z
	trim.Position = UDim2.fromOffset(-2, -2)
	trim.Size = UDim2.new(1, 4, 1, 4)
	trim.ScaleType = Enum.ScaleType.Slice
	trim.SliceCenter = Rect.new(36, 36, 72, 72)
	trim.SliceScale = scale
	return trim
end

-- The same enamel badge on battle portraits, roster cards and the detail header.
function SuperheroTheme.heroGradeBadge(parent: Instance, position: UDim2, size: UDim2, z: number): (number) -> ()
	local face = Instance.new("Frame")
	face.Name = "HeroGrade"
	face.Position = position
	face.Size = size
	face.ZIndex = z
	face.BorderSizePixel = 0
	face.Visible = false
	face.Parent = parent
	SuperheroTheme.stroke(face, COLORS.Ink, 1.5)

	local trim = SuperheroTheme.cardBevel(face, SLICES.Raid.Gold, 2, 0.2)
	local lip = cardLayer(face, "Highlight", 1)
	lip.Size = UDim2.fromScale(1, 0.18)
	lip.BackgroundTransparency = 0.54
	local shade = cardLayer(face, "Shadow", 1)
	shade.Position = UDim2.fromScale(0, 0.75)
	shade.Size = UDim2.fromScale(1, 0.25)
	shade.BackgroundColor3 = COLORS.Ink
	shade.BackgroundTransparency = 0.68
	local label = SuperheroTheme.text(
		"Value",
		"",
		COLORS.White,
		UDim2.fromScale(0.06, 0.03),
		UDim2.fromScale(0.88, 0.9),
		face,
		{ strokeThickness = 1.6, zIndex = 3 }
	)
	return function(grade: number)
		face.Visible = grade > 0
		trim.Visible = grade >= SummonConfig.MAX_GRADE
		label.Text = `+{grade}`
		SuperheroTheme.styleHeroGrade(face, grade)
	end
end

-- A plain box's trim: steel, or gold where the box is picked or ready to claim, with an optional
-- tint (green once done, as on the loyalty steps).
function SuperheroTheme.setTrim(trim: ImageLabel, gold: boolean, tint: Color3?)
	SuperheroTheme.movingBorder(trim, nil)
	trim.Image = if gold then SLICES.Raid.Gold else SLICES.Raid.Steel
	trim.ImageColor3 = tint or COLORS.White
end

-- A rarity card's trim, as styleCard colors it: gold metal for Legendary, the moving borders for Secret and
-- Divine, steel tinted the rarity's color otherwise (nil: locked).
function SuperheroTheme.rarityTrim(trim: ImageLabel, rarity: string?)
	if SuperheroTheme.movingBorder(trim, rarity) then
		trim.Image = SLICES.Raid.Silver
		trim.ImageColor3 = COLORS.White
		return
	end
	local key = rarity or "Locked"
	local gold = key == "Legendary"
	local color = COLORS.Rarity[key] or COLORS.Steel
	SuperheroTheme.setTrim(trim, gold, if gold then nil else color:Lerp(COLORS.White, 0.23))
end

local function buildFinish(glow: Frame, art: ImageLabel, layout: CardLayout)
	local plate = glow.Parent :: Frame
	local wide = layout == "Index"
	local z = glow.ZIndex
	glow.ClipsDescendants = true
	local field = cardLayer(glow, "Light", z)
	local reflect = Instance.new("UIGradient")
	reflect.Rotation = 38
	local point = NumberSequenceKeypoint.new
	reflect.Transparency = NumberSequence.new({
		point(0, 0.67),
		point(0.18, 0.89),
		point(0.181, 0.97),
		point(0.225, 0.97),
		point(0.226, 0.87),
		point(0.262, 0.87),
		point(0.263, 1),
		point(1, 1),
	})
	reflect.Parent = field
	local rays = cardImage(field, "Rays", UiIcons.Pets.Sunburst, z)
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(if wide then 0.23 else 0.5, if wide then 0.52 else 0.4)
	rays.Size = UDim2.fromScale(if wide then 0.9 else 1.65, 1.35)
	rays.ScaleType = Enum.ScaleType.Fit
	rays.ImageTransparency = if layout == "Item" then 0.75 else 0.71

	-- Shade the edges, with a bright opening directly behind the artwork.
	local shade = cardLayer(glow, "Recess", z)
	shade.BackgroundColor3 = COLORS.Ink
	local sides = Instance.new("UIGradient")
	sides.Transparency = NumberSequence.new({
		point(0, 0.45),
		point(0.055, 0.72),
		point(0.3, 1),
		point(0.65, 1),
		point(0.95, 0.67),
		point(1, 0.38),
	})
	sides.Parent = shade

	local footer = cardLayer(glow, "Footer", z)
	footer.Visible = layout ~= "Preview"
	local edge = cardDivider[layout]
	local depth = Instance.new("UIGradient")
	depth.Rotation = if wide then 0 else 90
	depth.Transparency = NumberSequence.new({
		point(0, 0.68),
		point(0.1, 1),
		point(edge - 0.2, 1),
		point(edge - 0.014, 0.3),
		point(edge - 0.012, 0.17),
		point(edge, 0.17),
		point(edge + 0.002, 0.02),
		point(1, 0),
	})
	depth.Parent = footer

	local shadow = cardImage(glow, "Cast", "", z)
	shadow.ImageColor3 = COLORS.Ink
	shadow.ImageTransparency = 0.33
	shadow.Size = art.Size
	shadow.AnchorPoint = art.AnchorPoint
	shadow.Position = art.Position + UDim2.fromOffset(3, 6)
	local aspect = art:FindFirstChildOfClass("UIAspectRatioConstraint")
	if aspect then
		aspect:Clone().Parent = shadow
	end

	SuperheroTheme.cardBevel(plate, SLICES.Raid.Steel, z + 1, 0.37)
	local badge = plate:FindFirstChild("Grade") or plate:FindFirstChild("EquippedBadge")
	if badge and badge:IsA("Frame") then
		local bevel = Instance.new("UIGradient")
		bevel.Rotation = 90
		bevel.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.White),
			ColorSequenceKeypoint.new(0.7, COLORS.OffWhite),
			ColorSequenceKeypoint.new(0.71, COLORS.Muted),
			ColorSequenceKeypoint.new(1, COLORS.Steel),
		})
		bevel.Parent = badge
	end
end

function SuperheroTheme.styleCard(glow: Frame, art: ImageLabel, rarity: string?, layout: CardLayout)
	local plate = glow.Parent :: Frame
	if not glow:FindFirstChild("Cast") then
		buildFinish(glow, art, layout)
	end
	local shadow = glow:FindFirstChild("Cast") :: ImageLabel
	local source = if rarity then art.Image else ""
	if
		shadow.Image ~= source
		or shadow.ImageRectOffset ~= art.ImageRectOffset
		or shadow.ImageRectSize ~= art.ImageRectSize
	then
		shadow.Image = source
		shadow.ImageRectOffset = art.ImageRectOffset
		shadow.ImageRectSize = art.ImageRectSize
		shadow.ScaleType = art.ScaleType
		shadow.ResampleMode = art.ResampleMode
	end
	local key = rarity or "Locked"
	if glow:GetAttribute("Finish") == key then
		return
	end
	glow:SetAttribute("Finish", key)
	local color = COLORS.Rarity[key] or COLORS.Steel
	SuperheroTheme.rarityTrim(plate:FindFirstChild("Bevel") :: ImageLabel, rarity)
	local light = glow:FindFirstChild("Light") :: Frame
	light.Visible = rarity ~= nil
	local rays = light:FindFirstChild("Rays") :: ImageLabel
	rays.ImageColor3 = color:Lerp(COLORS.White, 0.42)
	local footer = glow:FindFirstChild("Footer") :: Frame
	local grad = footer:FindFirstChildOfClass("UIGradient") :: UIGradient
	local edge = cardDivider[layout]
	local stop = ColorSequenceKeypoint.new
	grad.Color = ColorSequence.new({
		stop(0, COLORS.Ink),
		stop(edge - 0.014, COLORS.Ink),
		stop(edge - 0.012, color:Lerp(COLORS.White, 0.23)),
		stop(edge, color),
		stop(edge + 0.002, color:Lerp(COLORS.Ink, 0.73)),
		stop(1, COLORS.Ink),
	})
end

return SuperheroTheme
