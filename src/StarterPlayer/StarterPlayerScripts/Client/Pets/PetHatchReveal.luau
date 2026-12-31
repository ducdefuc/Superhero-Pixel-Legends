--!strict
-- Unique 16-bit Superhero Bio-Hatchery Pet Hatch Reveal (100% distinct from Cosmic Hero Summon!):
-- ZERO recycled PortalBg, ZERO SummonGalaxy, ZERO horizontal Ult slash, ZERO boxy summary cards!
-- 1. Bio-Incubator Release: Egg starts sealed inside a glowing translucent Glass Incubator Pod
--    over the Bio-Hatchery Chamber pad; steam puffs hiss out as the glass tube retracts skyward!
-- 2. Living Hopping Egg & Electric Coil Mutation Surges: The egg hops alive with squash-and-stretch!
--    Higher rarities fire twin jagged electric lightning arcs from the left & right lab bio-coils
--    with escalating lab alerts ("ENERGY SPIKE!" -> "GOLD MUTATION SURGE!!" -> "CELESTIAL EVOLUTION!!")
--    mutating the egg tier-by-tier with custom anticipation VFX & flaking shell chips!
-- 3. Pre-Hatch Crack Light + Physical Split-Shell Explosion: Flaring pixel god-rays blaze out of a
--    jagged crack across the egg belly -> top eggshell cap PHYSICALLY ROCKETS SKYWARD spinning while
--    the pet LEAPS UP OUT OF THE CRACKED BOTTOM SHELL with a joyful double victory bounce!
-- 4. Comic Sunburst & Paw-Print Celebration: Giant spinning 16-bit Comic Sunburst erupts behind the
--    pet alongside showering pixel Paw-Print confetti, custom rarity egg pieces (crowns, flames,
--    unfolding Divine Angel Wings!), cascading stars, Paw-Seal Grade Stamp + Perfect S-Grade burst,
--    and a sleek Bio-Lab Spec Readout sliding in at the bottom!
-- 5. Popcorn Nursery Bay (HATCH x10 / FAST HATCH): 10 pets pop one-by-one out of mini cracked
--    shells onto glowing isometric Bio-Nest Emitter Pads with spinning Sunbursts on big pulls!

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PetTypes = require(ReplicatedStorage.Features.Pets.PetTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type HatchResult = PetTypes.HatchResult

export type Options = {
	skip: boolean?,
}

type DriftingMote = {
	frame: Frame,
	baseX: number,
	speed: number,
	phase: number,
}

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices
local PET_ICONS = UiIcons.Pets
local GRADE_COLORS = MenuKit.GRADE_COLORS
local ROLE_COLORS = MenuKit.PET_ROLE_COLORS

local RARITY_ORDER = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" }
local RARITY_TIER: { [string]: number } = {
	Rare = 1,
	Epic = 2,
	Legendary = 3,
	Mythic = 4,
	Secret = 5,
	Divine = 6,
}
local BIG_RARITIES: { [string]: boolean } = {
	Legendary = true,
	Mythic = true,
	Secret = true,
	Divine = true,
}
local SURGE_ALERTS: { [string]: string } = {
	Epic = "BIO-ENERGY SPIKE!",
	Legendary = "GOLD MUTATION SURGE!!",
	Mythic = "CRITICAL OVERLOAD!!",
	Secret = "ANOMALY BREACH!!",
	Divine = "CELESTIAL EVOLUTION!!",
}

local NEST_FLOOR_Y = 0.645
local EGG_HEIGHT = 0.325
local PET_HEIGHT = 0.375
local PET_MAX_WIDTH = 0.56
local MANY_PACE = 0.70
local SUMMARY_COLUMNS = 5
local LAB_MOTES = 18

local PetHatchReveal = {}

local function makeSprite(
	name: string,
	art: SpriteSheets.Image,
	height: number,
	parent: Instance,
	zIndex: number
): ImageLabel
	local made = Instance.new("ImageLabel")
	made.Name = name
	made.BackgroundTransparency = 1
	made.Image = art.image
	made.ResampleMode = Enum.ResamplerMode.Pixelated
	made.ScaleType = Enum.ScaleType.Fit
	made.AnchorPoint = Vector2.new(0.5, 0.5)
	made.SizeConstraint = Enum.SizeConstraint.RelativeYY
	made.Size = UDim2.fromScale(height * art.size.X / math.max(art.size.Y, 1), height)
	made.ZIndex = zIndex
	made.Parent = parent
	return made
end

local function tween(
	object: Instance,
	seconds: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?,
	delay: number?
): Tween
	local made = TweenService:Create(
		object,
		TweenInfo.new(
			seconds,
			style or Enum.EasingStyle.Quad,
			direction or Enum.EasingDirection.Out,
			0,
			false,
			delay or 0
		),
		goal
	)
	made:Play()
	return made
end

local function popScale(object: GuiObject, duration: number, fromScale: number, toScale: number, delay: number?)
	local existing = object:FindFirstChildOfClass("UIScale")
	local uiScale: UIScale
	if existing then
		uiScale = existing
	else
		local created = Instance.new("UIScale")
		created.Parent = object
		uiScale = created
	end
	uiScale.Scale = fromScale
	tween(uiScale, duration, { Scale = toScale }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, delay)
end

-- Soft hiss of pixel steam/bio-bubbles puffing out sideways when the Glass Incubator unlocks!
local function spawnSteamPuff(parent: Instance, origin: Vector2, color: Color3, count: number, zIndex: number)
	for i = 1, count do
		local puff = Instance.new("Frame")
		puff.Name = "SteamPuff"
		puff.AnchorPoint = Vector2.new(0.5, 0.5)
		local sz = 6 + (i % 4) * 3
		puff.Size = UDim2.fromOffset(sz, sz)
		puff.Position = UDim2.fromScale(origin.X + (math.random() - 0.5) * 0.14, origin.Y)
		puff.BackgroundColor3 = if i % 2 == 0 then COLORS.White else color:Lerp(COLORS.White, 0.45)
		puff.BackgroundTransparency = 0.15
		puff.BorderSizePixel = 0
		puff.ZIndex = zIndex
		puff.Parent = parent
		local dirX = if i % 2 == 0 then 1 else -1
		local driftX = dirX * (0.08 + math.random() * 0.16)
		local driftY = -0.04 - math.random() * 0.14
		local dur = 0.34 + math.random() * 0.22
		tween(puff, dur, {
			Position = UDim2.fromScale(origin.X + driftX, origin.Y + driftY),
			BackgroundTransparency = 1,
		})
		task.delay(dur + 0.04, function()
			if puff.Parent then
				puff:Destroy()
			end
		end)
	end
end

-- Jagged multi-segment electric lightning beam zapping straight from a chamber bio-coil into the egg!
local function spawnCoilArc(parent: Instance, fromPos: Vector2, toPos: Vector2, color: Color3, zIndex: number)
	local segments = 6
	local points: { Vector2 } = { fromPos }
	for s = 1, segments - 1 do
		local t = s / segments
		local base = fromPos:Lerp(toPos, t)
		local jitterY = (math.random() * 2 - 1) * 0.055
		local jitterX = (math.random() * 2 - 1) * 0.015
		table.insert(points, Vector2.new(base.X + jitterX, base.Y + jitterY))
	end
	table.insert(points, toPos)

	local arcFolder = Instance.new("Frame")
	arcFolder.Name = "CoilArc"
	arcFolder.BackgroundTransparency = 1
	arcFolder.Size = UDim2.fromScale(1, 1)
	arcFolder.ZIndex = zIndex
	arcFolder.Parent = parent

	for s = 1, #points - 1 do
		local a = points[s]
		local b = points[s + 1]
		local mid = a:Lerp(b, 0.5)
		local dx = b.X - a.X
		local dy = b.Y - a.Y
		local len = math.sqrt(dx * dx + dy * dy)
		local deg = math.deg(math.atan2(dy, dx))

		local glowBar = Instance.new("Frame")
		glowBar.AnchorPoint = Vector2.new(0.5, 0.5)
		glowBar.Position = UDim2.fromScale(mid.X, mid.Y)
		glowBar.Size = UDim2.new(len + 0.008, 0, 0, 10)
		glowBar.Rotation = deg
		glowBar.BackgroundColor3 = color
		glowBar.BackgroundTransparency = 0.25
		glowBar.BorderSizePixel = 0
		glowBar.ZIndex = zIndex
		glowBar.Parent = arcFolder

		local coreBar = Instance.new("Frame")
		coreBar.AnchorPoint = Vector2.new(0.5, 0.5)
		coreBar.Position = UDim2.fromScale(mid.X, mid.Y)
		coreBar.Size = UDim2.new(len + 0.006, 0, 0, 4)
		coreBar.Rotation = deg
		coreBar.BackgroundColor3 = COLORS.White
		coreBar.BorderSizePixel = 0
		coreBar.ZIndex = zIndex + 1
		coreBar.Parent = arcFolder

		tween(glowBar, 0.22, { BackgroundTransparency = 1 })
		tween(coreBar, 0.18, { BackgroundTransparency = 1 })
	end

	task.delay(0.25, function()
		if arcFolder.Parent then
			arcFolder:Destroy()
		end
	end)
end

-- Joyful shower of pixel Paw-Print confetti + bright party shards bursting out of the hatched egg!
local function spawnPawConfetti(
	parent: Instance,
	origin: Vector2,
	palette: { Color3 },
	pawCount: number,
	shardCount: number,
	zIndex: number
)
	-- Cute bouncing pixel Paw-Prints fanning upward & raining gently down!
	for i = 1, pawCount do
		local paw = Instance.new("ImageLabel")
		paw.Name = "PawConfetti"
		paw.AnchorPoint = Vector2.new(0.5, 0.5)
		local sz = 18 + (i % 3) * 7
		paw.Size = UDim2.fromOffset(sz, sz)
		paw.Position = UDim2.fromScale(origin.X, origin.Y)
		paw.BackgroundTransparency = 1
		paw.Image = PET_ICONS.PawSpark
		paw.ImageColor3 = palette[((i - 1) % #palette) + 1]
		paw.ResampleMode = Enum.ResamplerMode.Pixelated
		paw.ScaleType = Enum.ScaleType.Fit
		paw.Rotation = math.random(-35, 35)
		paw.ZIndex = zIndex
		paw.Parent = parent

		local spread = ((i - 0.5) / pawCount) * math.pi * 1.45 - math.pi * 1.225 + (math.random() - 0.5) * 0.22
		local dist = 0.22 + math.random() * 0.26
		local peakX = origin.X + math.cos(spread) * dist
		local peakY = origin.Y + math.sin(spread) * dist * 0.95
		local popDur = 0.34 + math.random() * 0.14
		tween(paw, popDur, {
			Position = UDim2.fromScale(peakX, peakY),
			Rotation = paw.Rotation + math.random(-90, 90),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		tween(paw, 0.52, {
			Position = UDim2.fromScale(peakX + (math.random() - 0.5) * 0.06, peakY + 0.16),
			ImageTransparency = 1,
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.In, popDur)
		task.delay(popDur + 0.56, function()
			if paw.Parent then
				paw:Destroy()
			end
		end)
	end

	-- Bright confetti pixel chips & shell flakes
	for i = 1, shardCount do
		local chip = Instance.new("Frame")
		chip.Name = "ConfettiChip"
		chip.AnchorPoint = Vector2.new(0.5, 0.5)
		local w = 5 + (i % 4) * 3
		local h = if i % 2 == 0 then w else math.max(4, w - 3)
		chip.Size = UDim2.fromOffset(w, h)
		chip.Position = UDim2.fromScale(origin.X, origin.Y)
		chip.BackgroundColor3 = palette[((i - 1) % #palette) + 1]
		chip.BorderSizePixel = 0
		chip.Rotation = math.random(0, 360)
		chip.ZIndex = zIndex
		chip.Parent = parent

		local ang = (i / shardCount) * math.pi * 2 + (math.random() - 0.5) * 0.3
		local dist = 0.16 + math.random() * 0.34
		local dur = 0.42 + math.random() * 0.26
		tween(chip, dur, {
			Position = UDim2.fromScale(origin.X + math.cos(ang) * dist, origin.Y + math.sin(ang) * dist + 0.06),
			Rotation = chip.Rotation + math.random(-200, 200),
			BackgroundTransparency = 1,
		})
		task.delay(dur + 0.05, function()
			if chip.Parent then
				chip:Destroy()
			end
		end)
	end
end

-- Expanding pixel ring ripple along the Bio-Nest pad floor!
local function spawnPadPulse(
	parent: Instance,
	center: Vector2,
	color: Color3,
	toW: number,
	toH: number,
	duration: number,
	zIndex: number
)
	local pulse = Instance.new("ImageLabel")
	pulse.Name = "PadPulse"
	pulse.AnchorPoint = Vector2.new(0.5, 0.5)
	pulse.Position = UDim2.fromScale(center.X, center.Y)
	pulse.SizeConstraint = Enum.SizeConstraint.RelativeYY
	pulse.Size = UDim2.fromScale(0.10, 0.04)
	pulse.BackgroundTransparency = 1
	pulse.Image = PET_ICONS.NestPad
	pulse.ImageColor3 = color:Lerp(COLORS.White, 0.35)
	pulse.ImageTransparency = 0.05
	pulse.ResampleMode = Enum.ResamplerMode.Pixelated
	pulse.ScaleType = Enum.ScaleType.Fit
	pulse.ZIndex = zIndex
	pulse.Parent = parent

	tween(pulse, duration, {
		Size = UDim2.fromScale(toW, toH),
		ImageTransparency = 1,
	}, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
	task.delay(duration + 0.04, function()
		if pulse.Parent then
			pulse:Destroy()
		end
	end)
end

-- Launches custom rarity egg shell pieces (ice shards, crystal fragments, void squares) outward!
local function spawnPieceBurst(
	parent: Instance,
	art: SpriteSheets.Image,
	height: number,
	center: Vector2,
	directions: { Vector2 },
	seconds: number,
	zIndex: number
)
	for _, offset in directions do
		local piece = makeSprite("ShellPiece", art, height, parent, zIndex)
		piece.Position = UDim2.fromScale(center.X, center.Y)
		piece.Rotation = math.random(-45, 45)
		local goal = UDim2.fromScale(center.X + offset.X, center.Y + offset.Y)
		tween(piece, seconds, { Position = goal, Rotation = piece.Rotation + math.random(-110, 110) })
		tween(
			piece,
			seconds * 0.45,
			{ ImageTransparency = 1 },
			Enum.EasingStyle.Linear,
			Enum.EasingDirection.In,
			seconds * 0.55
		)
		task.delay(seconds + 0.05, function()
			if piece.Parent then
				piece:Destroy()
			end
		end)
	end
end

-- What AUTO SELL sold it for, on a pet it sold the moment it hatched.
local function soldText(gems: number): string
	return `SOLD +{SuperheroTheme.withCommas(gems)}`
end

-- Builds one Popcorn Nursery Bay slot for HATCH x10 / FAST HATCH!
-- Each pet hops out of a popping mini eggshell onto its own glowing isometric Bio-Nest Pad!
local function buildNurserySlot(
	parent: Instance,
	position: UDim2,
	size: UDim2,
	result: HatchResult,
	spinners: { ImageLabel },
	popDelay: number
): Frame
	local definition = PetDefinitions[result.petId]
	local rarity = if definition then definition.rarity else "Rare"
	local grade = PetStats.grade(result.quality)
	local color = COLORS.Rarity[rarity] or COLORS.Steel
	local big = BIG_RARITIES[rarity] == true
	local isPerfect = grade == "S"

	local slot = Instance.new("Frame")
	slot.Name = `Nursery_{result.id}`
	slot.AnchorPoint = Vector2.new(0.5, 0.5)
	slot.Position = position
	slot.Size = size
	slot.BackgroundTransparency = 1
	slot.ZIndex = 5
	slot.Parent = parent

	-- Sleek glowing Bio-Nest Emitter Pad resting right beneath each pet's feet!
	local nestPad = Instance.new("ImageLabel")
	nestPad.Name = "BioNest"
	nestPad.AnchorPoint = Vector2.new(0.5, 0.5)
	nestPad.Position = UDim2.fromScale(0.5, 0.655)
	nestPad.Size = UDim2.fromScale(0.86, 0.24)
	nestPad.BackgroundTransparency = 1
	nestPad.Image = PET_ICONS.NestPad
	nestPad.ImageColor3 = color:Lerp(COLORS.White, 0.22)
	nestPad.ResampleMode = Enum.ResamplerMode.Pixelated
	nestPad.ScaleType = Enum.ScaleType.Fit
	nestPad.ZIndex = 4
	nestPad.Parent = slot

	-- Spinning 16-bit Comic Sunburst Spotlight behind Legendary+ and Perfect S-Grade pets!
	local sunburst = Instance.new("ImageLabel")
	sunburst.Name = "PetSunburst"
	sunburst.AnchorPoint = Vector2.new(0.5, 0.5)
	sunburst.Position = UDim2.fromScale(0.5, 0.41)
	sunburst.Size = UDim2.fromScale(if big then 1.22 else 0.86, if big then 0.88 else 0.62)
	sunburst.BackgroundTransparency = 1
	sunburst.Image = PET_ICONS.Sunburst
	sunburst.ImageColor3 = if big then color:Lerp(COLORS.White, 0.16) else color:Lerp(COLORS.White, 0.30)
	sunburst.ImageTransparency = if big then 0.10 elseif isPerfect then 0.22 else 0.58
	sunburst.ResampleMode = Enum.ResamplerMode.Pixelated
	sunburst.ScaleType = Enum.ScaleType.Fit
	sunburst.ZIndex = 4
	sunburst.Parent = slot
	if big or isPerfect then
		table.insert(spinners, sunburst)
	end

	-- Full-body standing pixel pet hopping happily onto its Bio-Nest!
	local petArt = SpriteSheets.pets[result.petId]
	local petLabel: ImageLabel? = nil
	if petArt then
		local made = Instance.new("ImageLabel")
		made.Name = "Pet"
		made.AnchorPoint = Vector2.new(0.5, 1)
		made.Position = UDim2.fromScale(0.5, 0.655)
		made.Size = UDim2.fromScale(0.86, 0.56)
		made.BackgroundTransparency = 1
		made.Image = petArt.picture.image
		made.ResampleMode = Enum.ResamplerMode.Pixelated
		made.ScaleType = Enum.ScaleType.Fit
		made.ImageTransparency = if result.soldGems then 0.45 else 0
		made.ZIndex = 6
		made.Parent = slot
		petLabel = made
	end

	-- Popcorn Mini Shell-Cap Pop animation right when this slot reveals!
	task.delay(popDelay, function()
		if not slot.Parent then
			return
		end
		local miniCap = Instance.new("ImageLabel")
		miniCap.Name = "MiniShellCap"
		miniCap.AnchorPoint = Vector2.new(0.5, 0.5)
		miniCap.Position = UDim2.fromScale(0.5, 0.42)
		miniCap.Size = UDim2.fromScale(0.52, 0.28)
		miniCap.BackgroundTransparency = 1
		miniCap.Image = PET_ICONS.ShellTop
		miniCap.ImageColor3 = color:Lerp(COLORS.White, 0.40)
		miniCap.ResampleMode = Enum.ResamplerMode.Pixelated
		miniCap.ScaleType = Enum.ScaleType.Fit
		miniCap.ZIndex = 9
		miniCap.Parent = slot
		tween(miniCap, 0.38, {
			Position = UDim2.fromScale(0.72, -0.05),
			Rotation = 195,
			ImageTransparency = 1,
		})
		task.delay(0.42, function()
			if miniCap.Parent then
				miniCap:Destroy()
			end
		end)

		if petLabel and petLabel.Parent then
			petLabel.Position = UDim2.fromScale(0.5, 0.56)
			tween(petLabel, 0.26, { Position = UDim2.fromScale(0.5, 0.655) }, Enum.EasingStyle.Bounce)
		end

		-- 3 mini paw sparks popping off the shell!
		for p = 1, 3 do
			local paw = Instance.new("ImageLabel")
			paw.AnchorPoint = Vector2.new(0.5, 0.5)
			paw.Position = UDim2.fromScale(0.5, 0.45)
			paw.Size = UDim2.fromOffset(14, 14)
			paw.BackgroundTransparency = 1
			paw.Image = PET_ICONS.PawSpark
			paw.ImageColor3 = if p == 1 then COLORS.GoldLight else color:Lerp(COLORS.White, 0.3)
			paw.ResampleMode = Enum.ResamplerMode.Pixelated
			paw.ScaleType = Enum.ScaleType.Fit
			paw.ZIndex = 9
			paw.Parent = slot
			local dx = (p - 2) * 0.34
			tween(paw, 0.38, {
				Position = UDim2.fromScale(0.5 + dx, 0.14),
				Rotation = dx * 90,
				ImageTransparency = 1,
			})
			task.delay(0.42, function()
				if paw.Parent then
					paw:Destroy()
				end
			end)
		end
	end)

	-- Tilted Paw-Seal Grade Stamp (top-left)
	local gradeBadge = Instance.new("Frame")
	gradeBadge.Name = "Grade"
	gradeBadge.Position = UDim2.fromScale(0.05, 0.05)
	gradeBadge.Size = UDim2.fromScale(0.25, 0.175)
	gradeBadge.Rotation = -8
	gradeBadge.BackgroundColor3 = GRADE_COLORS[grade]
	gradeBadge.BorderSizePixel = 0
	gradeBadge.ZIndex = 8
	gradeBadge.Parent = slot
	SuperheroTheme.corner(gradeBadge, 3)
	SuperheroTheme.stroke(
		gradeBadge,
		if isPerfect then COLORS.GoldLight else COLORS.Ink,
		if isPerfect then 2.2 else 1.8
	)
	SuperheroTheme.text(
		"Letter",
		grade,
		COLORS.White,
		UDim2.fromScale(0.06, 0.06),
		UDim2.fromScale(0.88, 0.88),
		gradeBadge,
		{ strokeThickness = 1.6, zIndex = 9 }
	)

	-- EQUIPPED, or what AUTO SELL got for it (an equipped pet is never sold).
	if result.equipped or result.soldGems then
		local eqBadge = Instance.new("Frame")
		eqBadge.Name = if result.soldGems then "Sold" else "Equipped"
		eqBadge.AnchorPoint = Vector2.new(1, 0)
		eqBadge.Position = UDim2.fromScale(0.96, 0.05)
		eqBadge.Size = UDim2.fromScale(0.52, 0.13)
		eqBadge.BackgroundColor3 = COLORS.White
		eqBadge.BorderSizePixel = 0
		eqBadge.ZIndex = 8
		eqBadge.Parent = slot
		SuperheroTheme.corner(eqBadge, 3)
		SuperheroTheme.gradient(
			eqBadge,
			if result.soldGems then COLORS.CrimsonLight else COLORS.EmeraldLight,
			if result.soldGems then COLORS.CrimsonDeep else COLORS.EmeraldDeep,
			90
		)
		SuperheroTheme.stroke(eqBadge, COLORS.Ink, 1.5)
		SuperheroTheme.text(
			"Text",
			if result.soldGems then soldText(result.soldGems) else "EQUIPPED",
			COLORS.White,
			UDim2.fromScale(0.05, 0.10),
			UDim2.fromScale(0.90, 0.80),
			eqBadge,
			{ strokeThickness = 1.2, zIndex = 9 }
		)
	end

	-- Crisp Pet Name + Rarity Badge cleanly beneath the Bio-Nest
	SuperheroTheme.text(
		"Name",
		string.upper(if definition then definition.name else result.petId),
		if isPerfect then COLORS.GoldLight else COLORS.White,
		UDim2.fromScale(0.0, 0.72),
		UDim2.fromScale(1.0, 0.115),
		slot,
		{ strokeThickness = 1.9, zIndex = 7 }
	)

	local rarityBadge = SuperheroTheme.rarityBadge({
		name = "RarityPill",
		position = UDim2.fromScale(0.5, 0.85),
		size = UDim2.fromScale(0.76, 0.13),
		parent = slot,
		cornerPixels = 3,
		strokeThickness = 1.6,
		textStrokeThickness = 1.4,
		zIndex = 6,
	})
	rarityBadge.root.AnchorPoint = Vector2.new(0.5, 0)
	SuperheroTheme.setRarityBadge(rarityBadge, rarity)

	return slot
end

-- Plays the unique Superhero Bio-Hatchery reveal for `results` on `layer`, then calls onDone.
function PetHatchReveal.play(layer: Frame, results: { HatchResult }, onDone: () -> (), options: Options?)
	if #results == 0 then
		onDone()
		return
	end
	local opts = options or {}
	local many = #results > 1
	local pace = if many then MANY_PACE else 1

	local root = Instance.new("TextButton")
	root.Name = "HatchReveal"
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 1
	root.Parent = layer

	-- 100% solid deep lab ink base so PetsMenu NEVER peeks or ghosts through!
	local backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	backdrop.BackgroundColor3 = Color3.fromRGB(8, 14, 22)
	backdrop.BackgroundTransparency = 0
	backdrop.BorderSizePixel = 0
	backdrop.AnchorPoint = Vector2.new(0.5, 0.5)
	backdrop.Position = UDim2.fromScale(0.5, 0.5)
	backdrop.Size = UDim2.fromScale(3, 3)
	backdrop.ZIndex = 0
	backdrop.Parent = root

	-- Shakeable Stage holding the custom 16-bit Bio-Hatchery Chamber & all hatch VFX!
	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromScale(1, 1)
	stage.ZIndex = 2
	stage.Parent = root

	-- Full-screen 16-bit Superhero Bio-Hatchery Chamber with twin bubbling coils & floodlights!
	local chamberBg = Instance.new("ImageLabel")
	chamberBg.Name = "ChamberBg"
	chamberBg.AnchorPoint = Vector2.new(0.5, 0.5)
	chamberBg.Position = UDim2.fromScale(0.5, 0.5)
	chamberBg.Size = UDim2.fromScale(1.12, 1.12)
	chamberBg.BackgroundTransparency = 1
	chamberBg.Image = PET_ICONS.ChamberBg
	chamberBg.ImageColor3 = COLORS.White
	chamberBg.ResampleMode = Enum.ResamplerMode.Pixelated
	chamberBg.ScaleType = Enum.ScaleType.Crop
	chamberBg.ZIndex = 1
	chamberBg.Parent = stage

	-- Rarity-reactive chamber atmosphere wash (shifts lab lighting cleanly with rarity!)
	local chamberTint = Instance.new("Frame")
	chamberTint.Name = "ChamberTint"
	chamberTint.BackgroundColor3 = COLORS.Emerald
	chamberTint.BackgroundTransparency = 0.92
	chamberTint.BorderSizePixel = 0
	chamberTint.AnchorPoint = Vector2.new(0.5, 0.5)
	chamberTint.Position = UDim2.fromScale(0.5, 0.5)
	chamberTint.Size = UDim2.fromScale(2.5, 2.5)
	chamberTint.ZIndex = 2
	chamberTint.Parent = stage

	-- 18 gentle bio-motes / fireflies floating upward around the sanctuary chamber
	local labMotes: { DriftingMote } = {}
	for mIdx = 1, LAB_MOTES do
		local mote = Instance.new("Frame")
		mote.Name = `BioMote{mIdx}`
		mote.AnchorPoint = Vector2.new(0.5, 0.5)
		local sz = if mIdx % 3 == 0 then 6 else 4
		mote.Size = UDim2.fromOffset(sz, sz)
		mote.BackgroundColor3 = if mIdx % 2 == 0 then COLORS.GoldLight else Color3.fromRGB(130, 255, 214)
		mote.BorderSizePixel = 0
		mote.ZIndex = 3
		mote.Parent = stage
		table.insert(labMotes, {
			frame = mote,
			baseX = 0.08 + ((mIdx - 0.5) / LAB_MOTES) * 0.84,
			speed = 0.14 + (mIdx % 5) * 0.05,
			phase = (mIdx * 0.23) % 1,
		})
	end

	local flash = Instance.new("Frame")
	flash.Name = "Flash"
	flash.BackgroundColor3 = COLORS.White
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.AnchorPoint = Vector2.new(0.5, 0.5)
	flash.Position = UDim2.fromScale(0.5, 0.5)
	flash.Size = UDim2.fromScale(3, 3)
	flash.ZIndex = 20
	flash.Parent = root

	local title = SuperheroTheme.text(
		"Title",
		"NURSERY BAY",
		COLORS.GoldLight,
		UDim2.fromScale(0.5, 0.022),
		UDim2.fromScale(0.68, 0.068),
		root,
		{ strokeThickness = 2.6, zIndex = 12 }
	)
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Visible = false

	local hint = SuperheroTheme.text(
		"Hint",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.5, 0.942),
		UDim2.fromScale(0.56, 0.042),
		root,
		{ strokeThickness = 1.6, zIndex = 12 }
	)
	hint.AnchorPoint = Vector2.new(0.5, 0)

	local tapped = Instance.new("BindableEvent")
	local skipped = opts.skip == true
	local waitingForTap = false
	local finished = false

	local skipButton = SuperheroTheme.arcadeButton({
		name = "Skip",
		text = "SKIP",
		position = UDim2.fromScale(0.975, 0.026),
		size = UDim2.fromScale(0.105, 0.068),
		anchor = Vector2.new(1, 0),
		parent = root,
		palette = SuperheroTheme.BUTTONS.Cyan,
		zIndex = 14,
	})
	skipButton.root.Visible = not skipped and many
	skipButton.root.Activated:Connect(function()
		SoundPlayer.play("ui_tab")
		skipped = true
		tapped:Fire()
	end)
	root.Activated:Connect(function()
		if waitingForTap then
			SoundPlayer.play("ui_click")
			tapped:Fire()
		end
	end)

	-- Live 60fps loop: floating bio-motes, spinning comic sunbursts, joyful pet idle hop, camera shake!
	local hoverPet: ImageLabel? = nil
	local spinners: { ImageLabel } = {}
	local shakeAmount = 0
	local shakeEnd = 0
	local started = os.clock()

	local function shake(amount: number, seconds: number)
		shakeAmount = math.max(shakeAmount, amount)
		shakeEnd = math.max(shakeEnd, os.clock() + seconds)
	end

	local function setChamberLighting(color: Color3, intense: boolean)
		chamberBg.ImageColor3 = COLORS.White:Lerp(color, if intense then 0.34 else 0.16)
		chamberTint.BackgroundColor3 = color
		tween(chamberTint, 0.25, { BackgroundTransparency = if intense then 0.78 else 0.90 })
		for idx, mote in labMotes do
			mote.frame.BackgroundColor3 = if idx % 2 == 0 then color:Lerp(COLORS.White, 0.35) else COLORS.GoldLight
		end
	end

	local animating = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local elapsed = now - started

		for idx, mote in labMotes do
			if mote.frame.Parent then
				local p = (elapsed * mote.speed + mote.phase) % 1
				local mx = mote.baseX + math.sin(elapsed * 2.1 + idx) * 0.022
				mote.frame.Position = UDim2.fromScale(mx, 0.88 - p * 0.78)
				mote.frame.BackgroundTransparency = if p < 0.15
					then 1 - p / 0.15
					elseif p > 0.78 then (p - 0.78) / 0.22
					else 0.22
			end
		end

		if hoverPet and hoverPet.Parent then
			-- Playful living breathing/hop idle bounce!
			hoverPet.Position = UDim2.fromScale(0.5, NEST_FLOOR_Y - 0.015 - math.abs(math.sin(elapsed * 3.4)) * 0.020)
		end

		for idx, spinner in spinners do
			if spinner.Parent then
				local speed = if idx % 2 == 0 then -34 else 38
				spinner.Rotation = (elapsed * speed + idx * 30) % 360
			end
		end

		if now < shakeEnd then
			local left = math.clamp((shakeEnd - now) / 0.35, 0, 1)
			local mag = shakeAmount * left
			stage.Position = UDim2.new(0.5, (math.random() * 2 - 1) * mag, 0.5, (math.random() * 2 - 1) * mag)
		else
			shakeAmount = 0
			stage.Position = UDim2.fromScale(0.5, 0.5)
		end
	end)

	local function pause(seconds: number): boolean
		if skipped then
			return false
		end
		task.wait(seconds * pace)
		return not skipped
	end

	local function waitForTap()
		waitingForTap = true
		tapped.Event:Wait()
		waitingForTap = false
	end

	local function finish()
		if finished then
			return
		end
		finished = true
		animating:Disconnect()
		tapped:Destroy()
		root:Destroy()
		onDone()
	end

	-- Plays one bespoke Bio-Hatchery Incubator & Physical Shell-Pop Reveal!
	local function revealOne(scene: Frame, result: HatchResult, index: number)
		local definition = PetDefinitions[result.petId]
		local rarity = if definition then definition.rarity else "Rare"
		local targetTier = RARITY_TIER[rarity] or 1
		local finalEggArt = SpriteSheets.eggs.rarities[rarity] or SpriteSheets.eggs.rarities.Rare
		local finalColor = COLORS.Rarity[rarity] or COLORS.Steel
		local big = BIG_RARITIES[rarity] == true
		local eggCenter = Vector2.new(0.5, NEST_FLOOR_Y - EGG_HEIGHT * 0.48)
		local function pieceHeight(artSet: SpriteSheets.EggArt, name: string): number
			return EGG_HEIGHT * (artSet.pieceHeights[name] or 0.22)
		end

		title.Visible = false
		hint.Text = if many then `EGG {index} / {#results}` else ""
		setChamberLighting(COLORS.EmeraldLight, false)

		-- Sleek glowing Bio-Nest Emitter Pad right on the chamber floor
		local nestPad = Instance.new("ImageLabel")
		nestPad.Name = "ChamberNestPad"
		nestPad.AnchorPoint = Vector2.new(0.5, 0.5)
		nestPad.Position = UDim2.fromScale(0.5, NEST_FLOOR_Y + 0.005)
		nestPad.SizeConstraint = Enum.SizeConstraint.RelativeYY
		nestPad.Size = UDim2.fromScale(0.42, 0.14)
		nestPad.BackgroundTransparency = 1
		nestPad.Image = PET_ICONS.NestPad
		nestPad.ImageColor3 = COLORS.EmeraldLight
		nestPad.ResampleMode = Enum.ResamplerMode.Pixelated
		nestPad.ScaleType = Enum.ScaleType.Fit
		nestPad.ZIndex = 4
		nestPad.Parent = scene

		-- Top Lab Telemetry Banner (replaces cosmic text with Superhero Bio-Lab monitor!)
		local labBanner = Instance.new("Frame")
		labBanner.Name = "LabTelemetry"
		labBanner.AnchorPoint = Vector2.new(0.5, 0.5)
		labBanner.Position = UDim2.fromScale(0.5, 0.115)
		labBanner.Size = UDim2.fromScale(0.46, 0.072)
		labBanner.BackgroundColor3 = COLORS.Ink
		labBanner.BackgroundTransparency = 0.15
		labBanner.BorderSizePixel = 0
		labBanner.ZIndex = 12
		labBanner.Parent = scene
		SuperheroTheme.corner(labBanner, 4)
		local labStroke = SuperheroTheme.stroke(labBanner, COLORS.EmeraldLight, 2)
		local labText = SuperheroTheme.text(
			"Label",
			"INCUBATOR UNLOCKING...",
			COLORS.EmeraldLight,
			UDim2.fromScale(0.05, 0.12),
			UDim2.fromScale(0.90, 0.76),
			labBanner,
			{ strokeThickness = 1.8, zIndex = 13 }
		)
		popScale(labBanner, 0.20, 0.7, 1)

		-- === PHASE 1: GLASS INCUBATOR POD UNLOCK & STEAM HISS RELEASE ===
		local egg = makeSprite("Egg", SpriteSheets.eggs.plain, EGG_HEIGHT, scene, 6)
		egg.AnchorPoint = Vector2.new(0.5, 1)
		egg.Position = UDim2.fromScale(0.5, NEST_FLOOR_Y)

		local glassPod = Instance.new("ImageLabel")
		glassPod.Name = "GlassIncubator"
		glassPod.AnchorPoint = Vector2.new(0.5, 1)
		glassPod.Position = UDim2.fromScale(0.5, NEST_FLOOR_Y + 0.045)
		glassPod.SizeConstraint = Enum.SizeConstraint.RelativeYY
		glassPod.Size = UDim2.fromScale(0.46, 0.58)
		glassPod.BackgroundTransparency = 1
		glassPod.Image = PET_ICONS.IncubatorPod
		glassPod.ResampleMode = Enum.ResamplerMode.Pixelated
		glassPod.ScaleType = Enum.ScaleType.Fit
		glassPod.ZIndex = 8
		glassPod.Parent = scene

		if not pause(0.22) then
			return
		end

		-- Hiss of bio-steam + glass cylinder lifts rapidly skyward!
		SoundPlayer.play("hatch_incubator_unlock", { force = true })
		shake(6, 0.14)
		spawnSteamPuff(scene, Vector2.new(0.5, NEST_FLOOR_Y - 0.02), COLORS.EmeraldLight, 14, 9)
		spawnPadPulse(scene, Vector2.new(0.5, NEST_FLOOR_Y), COLORS.EmeraldLight, 0.65, 0.22, 0.36, 4)
		tween(
			glassPod,
			0.30 * pace,
			{ Position = UDim2.fromScale(0.5, -0.15), ImageTransparency = 0.25 },
			Enum.EasingStyle.Back,
			Enum.EasingDirection.In
		)
		task.delay(0.34 * pace, function()
			if glassPod.Parent then
				glassPod:Destroy()
			end
		end)

		if not pause(0.26) then
			return
		end

		-- === PHASE 2: LIVING EGG HOPS + TWIN BIO-COIL MUTATION SURGES!! ===
		local flame: ImageLabel? = nil
		local orbit: ImageLabel? = nil
		local crownPreview: ImageLabel? = nil
		local rareArt = SpriteSheets.eggs.rarities.Rare

		for step = 1, targetTier do
			if skipped then
				return
			end
			local stepRarity = RARITY_ORDER[step]
			local stepColor = COLORS.Rarity[stepRarity] or COLORS.Steel
			local stepArt = SpriteSheets.eggs.rarities[stepRarity] or rareArt
			local isUpgrade = step >= 2
			local isBigStep = step >= 3
			local isFinalStep = step == targetTier
			local aspect = stepArt.egg.size.X / math.max(stepArt.egg.size.Y, 1)
			local stepEggH = EGG_HEIGHT * (1 + (step - 1) * 0.025)

			-- Living squash -> excited hop -> land!
			local hopHeight = 0.065 + step * 0.014
			tween(egg, 0.07 * pace, {
				Size = UDim2.fromScale(stepEggH * aspect * 1.18, stepEggH * 0.80),
				Rotation = if step % 2 == 0 then -10 else 10,
			})
			if not pause(0.07) then
				return
			end

			-- Leap upward!
			SoundPlayer.playEggHop(step)
			tween(egg, 0.12 * pace, {
				Position = UDim2.fromScale(0.5, NEST_FLOOR_Y - hopHeight),
				Size = UDim2.fromScale(stepEggH * aspect * 0.88, stepEggH * 1.14),
				Rotation = if step % 2 == 0 then 12 else -12,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

			-- On any mutation above Rare, BOTH side lab coils zap jagged lightning arcs into the egg!
			if isUpgrade then
				SoundPlayer.play("hatch_coil_zap", { pitch = 0.94 + (step - 2) * 0.08, force = true })
				spawnCoilArc(scene, Vector2.new(0.07, 0.38), Vector2.new(0.5, eggCenter.Y - hopHeight), stepColor, 10)
				spawnCoilArc(scene, Vector2.new(0.93, 0.38), Vector2.new(0.5, eggCenter.Y - hopHeight), stepColor, 10)
				labText.Text = SURGE_ALERTS[stepRarity] or `{string.upper(stepRarity)} SURGE!!`
				labText.TextColor3 = stepColor:Lerp(COLORS.White, 0.22)
				SuperheroTheme.rarityStroke(labStroke, stepRarity)
				popScale(labBanner, 0.18, 1.24, 1.0)
			else
				labText.Text = "EGG HATCHING!"
				labText.TextColor3 = stepColor:Lerp(COLORS.White, 0.22)
				SuperheroTheme.rarityStroke(labStroke, stepRarity)
			end

			if not pause(0.12) then
				return
			end

			-- Flash & mutate to this tier's custom egg sprite right at peak hop, then thump down!
			flash.BackgroundColor3 = stepColor:Lerp(COLORS.White, 0.45)
			flash.BackgroundTransparency = if step >= 5 then 0.22 elseif isBigStep then 0.40 else 0.65
			tween(flash, 0.22, { BackgroundTransparency = 1 })

			egg.Image = stepArt.egg.image
			nestPad.ImageColor3 = stepColor:Lerp(COLORS.White, 0.22)
			setChamberLighting(stepColor, isBigStep)

			tween(egg, 0.11 * pace, {
				Position = UDim2.fromScale(0.5, NEST_FLOOR_Y),
				Size = UDim2.fromScale(stepEggH * aspect, stepEggH),
				Rotation = 0,
			}, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)

			shake(4 + step * 3.5, 0.22)
			spawnPadPulse(
				scene,
				Vector2.new(0.5, NEST_FLOOR_Y),
				stepColor,
				0.65 + step * 0.14,
				0.22 + step * 0.04,
				0.36,
				4
			)

			if isUpgrade then
				spawnPawConfetti(scene, eggCenter, { stepColor, COLORS.White, COLORS.GoldLight }, 3, 6, 9)
			end

			-- Tier-specific living anticipation VFX!
			if step == 3 and stepArt.pieces.flash then
				local made =
					makeSprite("CrownGleam", stepArt.pieces.flash, pieceHeight(stepArt, "flash") * 1.4, scene, 5)
				made.Position = UDim2.fromScale(eggCenter.X, eggCenter.Y - 0.05)
				popScale(made, 0.22 * pace, 0.2, 1.4)
				table.insert(spinners, made)
				crownPreview = made
			elseif step == 4 and stepArt.pieces.flame then
				if crownPreview and crownPreview.Parent then
					crownPreview:Destroy()
					crownPreview = nil
				end
				local made =
					makeSprite("MythicFlame", stepArt.pieces.flame, pieceHeight(stepArt, "flame") * 1.45, scene, 5)
				made.AnchorPoint = Vector2.new(0.5, 1)
				made.Position = UDim2.fromScale(0.5, NEST_FLOOR_Y - 0.01)
				popScale(made, 0.26 * pace, 0.2, 1.7)
				flame = made
			elseif step == 5 and stepArt.pieces.orbit then
				if flame and flame.Parent then
					flame:Destroy()
					flame = nil
				end
				local made =
					makeSprite("SecretOrbit", stepArt.pieces.orbit, pieceHeight(stepArt, "orbit") * 1.35, scene, 7)
				made.Position = UDim2.fromScale(eggCenter.X, eggCenter.Y)
				popScale(made, 0.24 * pace, 0.2, 1.55)
				table.insert(spinners, made)
				orbit = made
			elseif step == 6 then
				if orbit and orbit.Parent then
					orbit:Destroy()
					orbit = nil
				end
				SoundPlayer.play("hatch_coil_zap", { pitch = 1.32, force = true })
				spawnCoilArc(scene, Vector2.new(0.07, 0.22), eggCenter, COLORS.GoldLight, 10)
				spawnCoilArc(scene, Vector2.new(0.93, 0.22), eggCenter, COLORS.Rarity.Divine, 10)
			end

			if not pause(if isFinalStep then 0.18 else (if isBigStep then 0.22 else 0.16)) then
				return
			end
		end

		-- === PRE-HATCH PRESSURE BUILD: FLARING GOD-RAY CRACK BEAMS LEAKING OUT OF THE EGG! ===
		local crackLight = Instance.new("ImageLabel")
		crackLight.Name = "CrackLightBeams"
		crackLight.AnchorPoint = Vector2.new(0.5, 0.5)
		crackLight.Position = UDim2.fromScale(eggCenter.X, eggCenter.Y)
		crackLight.SizeConstraint = Enum.SizeConstraint.RelativeYY
		crackLight.Size = UDim2.fromScale(0.16, 0.16)
		crackLight.BackgroundTransparency = 1
		crackLight.Image = PET_ICONS.CrackLight
		crackLight.ImageColor3 = finalColor:Lerp(COLORS.White, 0.55)
		crackLight.ResampleMode = Enum.ResamplerMode.Pixelated
		crackLight.ScaleType = Enum.ScaleType.Fit
		crackLight.ZIndex = 9
		crackLight.Parent = scene

		-- Egg squashes down tightly ready to POP while glowing god-rays blast through the crack!
		SoundPlayer.play("hatch_crack_rumble", { force = true })
		tween(egg, 0.24 * pace, {
			Size = UDim2.fromScale(egg.Size.X.Scale * 1.24, egg.Size.Y.Scale * 0.78),
			Rotation = -5,
		})
		tween(crackLight, 0.26 * pace, {
			Size = UDim2.fromScale(if big then 0.68 else 0.52, if big then 0.68 else 0.52),
			Rotation = 12,
		}, Enum.EasingStyle.Back)
		shake(if big then 20 else 10, 0.28)
		if not pause(0.28) then
			return
		end

		-- === PHASE 3: PHYSICAL SPLIT-EGGSHELL EXPLOSION & JOYFUL PET LEAP!! ===
		SoundPlayer.playHatchPop(rarity)
		labBanner:Destroy()
		if crownPreview and crownPreview.Parent then
			crownPreview:Destroy()
		end
		crackLight:Destroy()
		egg:Destroy()

		flash.BackgroundColor3 = if big then COLORS.White else finalColor:Lerp(COLORS.White, 0.5)
		flash.BackgroundTransparency = if big then 0.04 else 0.26
		tween(flash, if big then 0.48 else 0.32, { BackgroundColor3 = finalColor, BackgroundTransparency = 1 })

		local quakeMag = if targetTier >= 5 then 28 elseif big then 20 else (if targetTier == 2 then 14 else 10)
		shake(quakeMag, if big then 0.45 else 0.28)
		setChamberLighting(finalColor, big)
		spawnPadPulse(
			scene,
			Vector2.new(0.5, NEST_FLOOR_Y),
			finalColor,
			if big then 1.45 else 1.05,
			if big then 0.46 else 0.34,
			0.52,
			4
		)

		-- 1. TOP CRACKED EGGSHELL CAP PHYSICALLY ROCKETS SKYWARD SPINNING WILDLY!
		local shellTint = finalColor:Lerp(COLORS.White, 0.42)
		local shellTop = Instance.new("ImageLabel")
		shellTop.Name = "FlyingShellTop"
		shellTop.AnchorPoint = Vector2.new(0.5, 0.5)
		shellTop.Position = UDim2.fromScale(0.5, eggCenter.Y - 0.06)
		shellTop.SizeConstraint = Enum.SizeConstraint.RelativeYY
		shellTop.Size = UDim2.fromScale(0.32, 0.21)
		shellTop.BackgroundTransparency = 1
		shellTop.Image = PET_ICONS.ShellTop
		shellTop.ImageColor3 = shellTint
		shellTop.ResampleMode = Enum.ResamplerMode.Pixelated
		shellTop.ScaleType = Enum.ScaleType.Fit
		shellTop.ZIndex = 11
		shellTop.Parent = scene
		tween(shellTop, 0.62, {
			Position = UDim2.fromScale(0.74, -0.22),
			Rotation = 310,
			ImageTransparency = 0.25,
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(0.65, function()
			if shellTop.Parent then
				shellTop:Destroy()
			end
		end)

		-- 2. CRACKED BOTTOM EGGSHELL CUP SITS ON THE NEST & POPS AWAY AFTER THE PET LEAPS FREE!
		local shellBot = Instance.new("ImageLabel")
		shellBot.Name = "CrackedShellBottom"
		shellBot.AnchorPoint = Vector2.new(0.5, 1)
		shellBot.Position = UDim2.fromScale(0.5, NEST_FLOOR_Y + 0.01)
		shellBot.SizeConstraint = Enum.SizeConstraint.RelativeYY
		shellBot.Size = UDim2.fromScale(0.32, 0.21)
		shellBot.BackgroundTransparency = 1
		shellBot.Image = PET_ICONS.ShellBottom
		shellBot.ImageColor3 = shellTint
		shellBot.ResampleMode = Enum.ResamplerMode.Pixelated
		shellBot.ScaleType = Enum.ScaleType.Fit
		shellBot.ZIndex = 9
		shellBot.Parent = scene
		tween(shellBot, 0.18, { Rotation = -10 })
		tween(
			shellBot,
			0.24,
			{ Rotation = 8, ImageTransparency = 1, Position = UDim2.fromScale(0.5, NEST_FLOOR_Y + 0.05) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In,
			0.28
		)
		task.delay(0.55, function()
			if shellBot.Parent then
				shellBot:Destroy()
			end
		end)

		-- 3. GIANT SPINNING 16-BIT COMIC SUNBURST RADIANCE WHEEL (ZERO horizontal Ult slash!)
		local outerSunburst = Instance.new("ImageLabel")
		outerSunburst.Name = "ComicSunburst"
		outerSunburst.AnchorPoint = Vector2.new(0.5, 0.5)
		outerSunburst.Position = UDim2.fromScale(0.5, eggCenter.Y - 0.01)
		outerSunburst.SizeConstraint = Enum.SizeConstraint.RelativeYY
		outerSunburst.Size = UDim2.fromScale(if big then 0.92 else 0.72, if big then 0.92 else 0.72)
		outerSunburst.BackgroundTransparency = 1
		outerSunburst.Image = PET_ICONS.Sunburst
		outerSunburst.ImageColor3 = finalColor:Lerp(COLORS.White, 0.14)
		outerSunburst.ImageTransparency = if big then 0.08 else 0.22
		outerSunburst.ResampleMode = Enum.ResamplerMode.Pixelated
		outerSunburst.ScaleType = Enum.ScaleType.Fit
		outerSunburst.ZIndex = 4
		outerSunburst.Parent = scene
		popScale(outerSunburst, 0.34, 0.12, 1)
		table.insert(spinners, outerSunburst)

		-- Counter-rotating golden inner Sunburst core for Legendary+ pulls!
		if big then
			local innerSunburst = Instance.new("ImageLabel")
			innerSunburst.Name = "InnerSunburst"
			innerSunburst.AnchorPoint = Vector2.new(0.5, 0.5)
			innerSunburst.Position = UDim2.fromScale(0.5, eggCenter.Y - 0.01)
			innerSunburst.SizeConstraint = Enum.SizeConstraint.RelativeYY
			innerSunburst.Size = UDim2.fromScale(0.58, 0.58)
			innerSunburst.BackgroundTransparency = 1
			innerSunburst.Image = PET_ICONS.Sunburst
			innerSunburst.ImageColor3 = COLORS.GoldLight:Lerp(COLORS.White, 0.35)
			innerSunburst.ImageTransparency = 0.22
			innerSunburst.ResampleMode = Enum.ResamplerMode.Pixelated
			innerSunburst.ScaleType = Enum.ScaleType.Fit
			innerSunburst.ZIndex = 5
			innerSunburst.Parent = scene
			popScale(innerSunburst, 0.30, 0.1, 1)
			table.insert(spinners, innerSunburst)
		end

		-- 4. JOYFUL PAW-PRINT CONFETTI + BRIGHT CELEBRATION SHARDS!
		spawnPawConfetti(
			scene,
			eggCenter,
			{ finalColor, COLORS.GoldLight, COLORS.White, finalColor:Lerp(COLORS.White, 0.45) },
			if big then 14 else 9,
			if big then 26 else 16,
			10
		)

		-- 5. CUSTOM RARITY EGG PIECES (Ice Shards, Royal Crown, Magma Flame, Void Squares, Divine Wings!)
		local pieces = finalEggArt.pieces
		if pieces.shards then
			spawnPieceBurst(scene, pieces.shards, pieceHeight(finalEggArt, "shards") * 1.15, eggCenter, {
				Vector2.new(-0.34, -0.22),
				Vector2.new(0.34, -0.22),
				Vector2.new(-0.22, 0.10),
				Vector2.new(0.22, 0.10),
				Vector2.new(0, -0.34),
			}, 0.72, 10)
		end
		if pieces.flash then
			local crown = makeSprite("CrownBurst", pieces.flash, pieceHeight(finalEggArt, "flash") * 1.35, scene, 10)
			crown.Position = UDim2.fromScale(eggCenter.X, eggCenter.Y)
			popScale(crown, 0.24, 0.2, 2.3)
			tween(crown, 0.65, { Rotation = 55 })
			tween(crown, 0.32, { ImageTransparency = 1 }, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0.34)
			task.delay(0.70, function()
				if crown.Parent then
					crown:Destroy()
				end
			end)
		end
		local activeFlame = flame
		if activeFlame and activeFlame.Parent then
			popScale(activeFlame, 0.20, 1.7, 2.6)
			tween(activeFlame, 0.60, { ImageTransparency = 1 })
			task.delay(0.65, function()
				if activeFlame.Parent then
					activeFlame:Destroy()
				end
			end)
		end
		local activeOrbit = orbit
		if activeOrbit and activeOrbit.Parent then
			activeOrbit:Destroy()
		end
		if pieces.squares then
			spawnPieceBurst(scene, pieces.squares, pieceHeight(finalEggArt, "squares") * 1.2, eggCenter, {
				Vector2.new(-0.34, -0.20),
				Vector2.new(0.34, -0.20),
				Vector2.new(-0.24, 0.14),
				Vector2.new(0.24, 0.14),
				Vector2.new(0, -0.34),
			}, 0.80, 10)
		end
		if pieces.galaxy then
			local wingH = pieceHeight(finalEggArt, "leftWing") * 1.18
			for side, name in { "leftWing", "rightWing" } do
				local wingArt = pieces[name]
				if wingArt then
					local dir = if side == 1 then -1 else 1
					local wing = makeSprite("DivineWing", wingArt, wingH, scene, 6)
					wing.Position = UDim2.fromScale(eggCenter.X, eggCenter.Y)
					wing.Rotation = dir * -45
					popScale(wing, 0.38, 0.2, 2.2)
					tween(wing, 0.48, {
						Position = UDim2.fromScale(eggCenter.X + dir * 0.17, eggCenter.Y - 0.03),
						Rotation = 0,
					}, Enum.EasingStyle.Back)
				end
			end
		end

		-- 6. THE FULL-BODY PIXEL PET LEAPS JOYFULLY OUT OF THE CRACKED SHELL WITH A VICTORY BOUNCE!!
		local petArt = SpriteSheets.pets[result.petId]
		if petArt then
			local height = PET_HEIGHT
			local width = height * petArt.picture.size.X / math.max(petArt.picture.size.Y, 1)
			if width > PET_MAX_WIDTH then
				height *= PET_MAX_WIDTH / width
			end
			local pet = makeSprite("Pet", petArt.picture, height, scene, 8)
			pet.AnchorPoint = Vector2.new(0.5, 1)
			pet.Position = UDim2.fromScale(0.5, NEST_FLOOR_Y - 0.01)
			popScale(pet, 0.28, 0.16, 1.08)
			-- Spring high out of the broken bottom shell, then bounce cleanly onto the Bio-Nest!
			tween(
				pet,
				0.22,
				{ Position = UDim2.fromScale(0.5, NEST_FLOOR_Y - 0.16) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.Out
			)
			task.delay(0.22, function()
				if pet.Parent then
					tween(
						pet,
						0.34,
						{ Position = UDim2.fromScale(0.5, NEST_FLOOR_Y - 0.015) },
						Enum.EasingStyle.Bounce,
						Enum.EasingDirection.Out
					)
					popScale(pet, 0.26, 1.08, 1.0)
				end
			end)
			task.delay(0.58, function()
				if pet.Parent then
					hoverPet = pet
				end
			end)
		end

		-- === PHASE 4: COMIC RARITY RIBBON, CASCADING STARS, PAW-SEAL GRADE & BIO-SPEC CARD!! ===
		local stampColor = if rarity == "Divine"
			then Color3.fromRGB(255, 240, 148)
			elseif rarity == "Secret" then Color3.fromRGB(234, 154, 255)
			else finalColor:Lerp(COLORS.White, 0.20)
		local stamp = SuperheroTheme.text(
			"RarityStamp",
			MenuKit.RARITY_STAMPS[rarity] or string.upper(rarity),
			stampColor,
			UDim2.fromScale(0.5, 0.082),
			UDim2.fromScale(0.56, if big then 0.100 else 0.080),
			scene,
			{ strokeThickness = 3.2, zIndex = 12 }
		)
		stamp.AnchorPoint = Vector2.new(0.5, 0.5)
		stamp.Rotation = -3
		popScale(stamp, 0.24, 2.2, 1, 0.04)

		-- Cascading pixel stars (DivineStar for Divine!)
		local starCount = HeroStats.STARS[rarity] or 3
		local starsRow = Instance.new("Frame")
		starsRow.Name = "StarsRow"
		starsRow.AnchorPoint = Vector2.new(0.5, 0.5)
		starsRow.Position = UDim2.fromScale(0.5, 0.162)
		starsRow.Size = UDim2.fromScale(0.36, 0.056)
		starsRow.BackgroundTransparency = 1
		starsRow.ZIndex = 12
		starsRow.Parent = scene

		local starsLayout = Instance.new("UIListLayout")
		starsLayout.FillDirection = Enum.FillDirection.Horizontal
		starsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		starsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		starsLayout.Padding = UDim.new(0, 5)
		starsLayout.Parent = starsRow

		local starList: { ImageLabel } = {}
		for sIdx = 1, HeroStats.MAX_STARS do
			local star = SuperheroTheme.icon(
				`Star{sIdx}`,
				UiIcons.Star,
				UDim2.new(),
				UDim2.fromScale(0.13, 0.95),
				starsRow,
				true
			)
			star.ZIndex = 13
			table.insert(starList, star)
		end
		MenuKit.showStars(starList, rarity, 0.13)
		for sIdx = 1, starCount do
			local star = starList[sIdx]
			if star then
				local starDelay = 0.08 + (sIdx - 1) * 0.055
				popScale(star, 0.20, 0, 1, starDelay)
				task.delay(starDelay, function()
					if scene.Parent then
						SoundPlayer.playStar(sIdx, false)
					end
				end)
			end
		end

		-- Pet Name + SLAMMING PAW-SEAL GRADE STAMP (Name first, Grade second!)
		local grade = PetStats.grade(result.quality)
		local textSize = math.max(math.floor(root.AbsoluteSize.Y * 0.060), 16)
		local nameRow = Instance.new("Frame")
		nameRow.Name = "NameRow"
		nameRow.BackgroundTransparency = 1
		nameRow.AnchorPoint = Vector2.new(0.5, 0.5)
		nameRow.Position = UDim2.fromScale(0.5, 0.715)
		nameRow.Size = UDim2.new(1, 0, 0, textSize + 14)
		nameRow.ZIndex = 12
		nameRow.Parent = scene

		local rowLayout = Instance.new("UIListLayout")
		rowLayout.FillDirection = Enum.FillDirection.Horizontal
		rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
		rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		rowLayout.Padding = UDim.new(0, math.floor(textSize * 0.35))
		rowLayout.Parent = nameRow

		local nameLabel = SuperheroTheme.text(
			"Name",
			string.upper(if definition then definition.name else result.petId),
			COLORS.White,
			UDim2.new(),
			UDim2.fromOffset(0, textSize + 10),
			nameRow,
			{ strokeThickness = 3.0, zIndex = 12 }
		)
		nameLabel.LayoutOrder = 1
		nameLabel.TextScaled = false
		nameLabel.TextSize = textSize
		nameLabel.AutomaticSize = Enum.AutomaticSize.X
		popScale(nameLabel, 0.22, 0.5, 1, 0.08)

		local gradeChip = Instance.new("Frame")
		gradeChip.Name = "Grade"
		gradeChip.LayoutOrder = 2
		gradeChip.BackgroundColor3 = GRADE_COLORS[grade]
		gradeChip.BorderSizePixel = 0
		gradeChip.Size = UDim2.fromOffset(textSize + 18, textSize + 12)
		gradeChip.Rotation = -8
		gradeChip.ZIndex = 13
		gradeChip.Parent = nameRow
		SuperheroTheme.corner(gradeChip, 5)
		SuperheroTheme.stroke(
			gradeChip,
			if grade == "S" then COLORS.GoldLight else COLORS.Ink,
			if grade == "S" then 3 else 2.6
		)
		-- Subtle pet paw-print watermark inside the Grade Seal!
		local pawMark = Instance.new("ImageLabel")
		pawMark.Name = "PawWatermark"
		pawMark.AnchorPoint = Vector2.new(0.5, 0.5)
		pawMark.Position = UDim2.fromScale(0.5, 0.5)
		pawMark.Size = UDim2.fromScale(0.84, 0.84)
		pawMark.BackgroundTransparency = 1
		pawMark.Image = PET_ICONS.PawSpark
		pawMark.ImageColor3 = COLORS.White
		pawMark.ImageTransparency = 0.72
		pawMark.ResampleMode = Enum.ResamplerMode.Pixelated
		pawMark.ScaleType = Enum.ScaleType.Fit
		pawMark.ZIndex = 13
		pawMark.Parent = gradeChip
		SuperheroTheme.text(
			"Letter",
			grade,
			COLORS.White,
			UDim2.fromScale(0.08, 0.06),
			UDim2.fromScale(0.84, 0.88),
			gradeChip,
			{ strokeThickness = 2.4, zIndex = 14 }
		)
		popScale(gradeChip, 0.26, 2.8, 1, 0.18)
		task.delay(0.18, function()
			if scene.Parent then
				SoundPlayer.play("hatch_grade_slam", { pitch = if grade == "S" then 1.15 else 1.0 })
			end
		end)

		-- BONUS S-GRADE GOLDEN PAW-BURST CELEBRATION!!
		if grade == "S" then
			task.delay(0.20, function()
				if scene.Parent then
					SoundPlayer.play("hatch_s_grade", { force = true })
					shake(8, 0.20)
					spawnPawConfetti(
						scene,
						Vector2.new(0.5, 0.715),
						{ COLORS.GoldLight, COLORS.Gold, COLORS.White },
						7,
						10,
						14
					)
				end
			end)
			local sTag = Instance.new("Frame")
			sTag.Name = "PerfectGradeTag"
			sTag.AnchorPoint = Vector2.new(0.5, 0.5)
			sTag.Position = UDim2.fromScale(0.76, 0.23)
			sTag.Size = UDim2.fromScale(0.25, 0.064)
			sTag.Rotation = 6
			sTag.BackgroundColor3 = COLORS.White
			sTag.BorderSizePixel = 0
			sTag.ZIndex = 13
			sTag.Parent = scene
			SuperheroTheme.corner(sTag, 4)
			SuperheroTheme.triGradient(sTag, COLORS.GoldLight, COLORS.Gold, COLORS.AmberDeep)
			SuperheroTheme.stroke(sTag, COLORS.Ink, 2.2)
			SuperheroTheme.text(
				"Text",
				"PERFECT S-GRADE!",
				COLORS.White,
				UDim2.fromScale(0.05, 0.10),
				UDim2.fromScale(0.90, 0.80),
				sTag,
				{ strokeThickness = 1.6, zIndex = 14 }
			)
			popScale(sTag, 0.24, 0.2, 1, 0.22)
		end

		if result.equipped or result.soldGems then
			local eqTag = Instance.new("Frame")
			eqTag.Name = if result.soldGems then "SoldBadge" else "EquippedBadge"
			eqTag.AnchorPoint = Vector2.new(0.5, 0.5)
			eqTag.Position = UDim2.fromScale(0.24, 0.23)
			eqTag.Size = UDim2.fromScale(0.20, 0.064)
			eqTag.Rotation = -6
			eqTag.BackgroundColor3 = COLORS.White
			eqTag.BorderSizePixel = 0
			eqTag.ZIndex = 13
			eqTag.Parent = scene
			SuperheroTheme.corner(eqTag, 4)
			if result.soldGems then
				SuperheroTheme.triGradient(eqTag, COLORS.CrimsonLight, COLORS.Crimson, COLORS.CrimsonDeep)
			else
				SuperheroTheme.triGradient(eqTag, COLORS.EmeraldLight, COLORS.Emerald, COLORS.EmeraldDeep)
			end
			SuperheroTheme.stroke(eqTag, COLORS.Ink, 2.2)
			SuperheroTheme.text(
				"Text",
				if result.soldGems then `{soldText(result.soldGems)} GEMS` else "EQUIPPED!",
				COLORS.White,
				UDim2.fromScale(0.06, 0.10),
				UDim2.fromScale(0.88, 0.80),
				eqTag,
				{ strokeThickness = 1.6, zIndex = 14 }
			)
			popScale(eqTag, 0.24, 0.2, 1, 0.20)
			task.delay(0.20, function()
				if scene.Parent then
					SoundPlayer.play(if result.soldGems then "prog_gems_clink" else "prog_equip")
				end
			end)
		end

		-- Sleek Bio-Lab Spec Readout sliding up below NameRow!
		if definition then
			local roleColor = ROLE_COLORS[definition.role] or COLORS.OffWhite
			local infoBar = Instance.new("Frame")
			infoBar.Name = "InfoBar"
			infoBar.AnchorPoint = Vector2.new(0.5, 0)
			infoBar.Position = UDim2.fromScale(0.5, 0.86)
			infoBar.Size = UDim2.fromScale(0.58, 0.132)
			infoBar.BackgroundColor3 = Color3.fromRGB(12, 22, 34)
			infoBar.BackgroundTransparency = 0.08
			infoBar.BorderSizePixel = 0
			infoBar.ZIndex = 12
			infoBar.Parent = scene
			SuperheroTheme.corner(infoBar, 4)
			SuperheroTheme.rarityStroke(SuperheroTheme.stroke(infoBar, finalColor, 2), rarity)

			local accentLeft = Instance.new("Frame")
			accentLeft.BackgroundColor3 = finalColor
			accentLeft.BorderSizePixel = 0
			accentLeft.Size = UDim2.new(0, 5, 1, 0)
			accentLeft.ZIndex = 13
			accentLeft.Parent = infoBar

			local rolePill = Instance.new("Frame")
			rolePill.Name = "RolePill"
			rolePill.Position = UDim2.fromScale(0.03, 0.12)
			rolePill.Size = UDim2.fromScale(0.16, 0.34)
			rolePill.BackgroundColor3 = roleColor:Lerp(COLORS.Ink, 0.55)
			rolePill.BorderSizePixel = 0
			rolePill.ZIndex = 13
			rolePill.Parent = infoBar
			SuperheroTheme.corner(rolePill, 3)
			SuperheroTheme.stroke(rolePill, roleColor, 1.4)
			SuperheroTheme.text(
				"Role",
				string.upper(definition.role),
				roleColor,
				UDim2.fromScale(0.06, 0.10),
				UDim2.fromScale(0.88, 0.80),
				rolePill,
				{ strokeThickness = 1.2, zIndex = 14 }
			)

			SuperheroTheme.text(
				"Passive",
				`TEAM: {string.upper(PetStats.describePassive(result.petId, result.quality))}`,
				COLORS.EmeraldLight,
				UDim2.fromScale(0.21, 0.11),
				UDim2.fromScale(0.76, 0.36),
				infoBar,
				{ align = Enum.TextXAlignment.Left, strokeThickness = 1.5, zIndex = 13 }
			)

			SuperheroTheme.text(
				"Skill",
				`AUTO SKILL: {string.upper(definition.skill.name)}  •  EVERY {string.format(
					"%g",
					definition.skill.cooldown
				)}S`,
				COLORS.GoldLight,
				UDim2.fromScale(0.03, 0.55),
				UDim2.fromScale(0.94, 0.34),
				infoBar,
				{ align = Enum.TextXAlignment.Center, strokeThickness = 1.5, zIndex = 13 }
			)
			tween(
				infoBar,
				0.28,
				{ Position = UDim2.fromScale(0.5, 0.785) },
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out,
				0.18
			)
		end

		if not pause(0.30) then
			return
		end
		hint.Text = if many then `EGG {index} / {#results}   •   TAP FOR NEXT EGG` else "TAP TO CONTINUE"
	end

	-- === PHASE 5: POPCORN NURSERY BAY SUMMARY (HATCH x10 / FAST HATCH!) ===
	local function showSummary()
		skipButton.root.Visible = false
		hoverPet = nil
		table.clear(spinners)
		title.Visible = true
		local sold = 0
		for _, result in results do
			sold += if result.soldGems then 1 else 0
		end
		title.Text = if sold == 0
			then `NURSERY BAY  •  {#results} NEW PETS!`
			else `NURSERY BAY  •  {#results - sold} KEPT, {sold} SOLD`
		hint.Text = ""
		setChamberLighting(COLORS.EmeraldLight, false)
		chamberTint.BackgroundTransparency = 0.88

		local count = #results
		local columns = math.min(count, SUMMARY_COLUMNS)
		local rows = math.ceil(count / SUMMARY_COLUMNS)
		local slotW = 0.178
		local slotH = 0.365
		local gapX = 0.012
		local gapY = 0.032
		local top = 0.485 - (rows * slotH + (rows - 1) * gapY) / 2

		for index, result in results do
			local row = (index - 1) // SUMMARY_COLUMNS
			local column = (index - 1) % SUMMARY_COLUMNS
			local inRow = math.min(count - row * SUMMARY_COLUMNS, columns)
			local rowWidth = inRow * slotW + (inRow - 1) * gapX
			local x = 0.5 - rowWidth / 2 + column * (slotW + gapX) + slotW / 2
			local y = top + row * (slotH + gapY) + slotH / 2
			local popDelay = (index - 1) * 0.065

			local slot = buildNurserySlot(
				stage,
				UDim2.fromScale(x, y),
				UDim2.fromScale(slotW, slotH),
				result,
				spinners,
				popDelay
			)
			popScale(slot, 0.22, 0.3, 1, popDelay)

			local definition = PetDefinitions[result.petId]
			local rarity = if definition then definition.rarity else "Rare"
			local isSpecial = BIG_RARITIES[rarity] or PetStats.grade(result.quality) == "S"
			task.delay(popDelay, function()
				if stage.Parent then
					SoundPlayer.play("reveal_summary_pop", {
						pitch = 0.94 + (index - 1) * 0.035,
						volume = if isSpecial then 1.15 else 0.9,
					})
				end
			end)
			if isSpecial then
				local burstColor = if BIG_RARITIES[rarity]
					then (COLORS.Rarity[rarity] or COLORS.Gold)
					else COLORS.GoldLight
				task.delay(popDelay + 0.06, function()
					if stage.Parent then
						spawnPadPulse(stage, Vector2.new(x, y + 0.06), burstColor, 0.32, 0.11, 0.40, 7)
						SoundPlayer.play("reveal_star_pop", { pitch = 1.18 })
					end
				end)
			end
		end

		local ok = SuperheroTheme.arcadeButton({
			name = "Continue",
			text = if sold == 0 then "KEEP ALL PETS!" else "CONTINUE",
			position = UDim2.fromScale(0.5, 0.892),
			size = UDim2.fromScale(0.25, 0.084),
			anchor = Vector2.new(0.5, 0),
			parent = root,
			palette = {
				top = COLORS.EmeraldLight,
				mid = COLORS.Emerald,
				deep = COLORS.EmeraldDeep,
				text = COLORS.White,
				slice = SLICES.Buttons.Emerald,
			},
			zIndex = 14,
		})
		popScale(ok.root, 0.22, 0.7, 1, math.min(count * 0.055, 0.48))
		ok.root.Activated:Connect(function()
			SoundPlayer.play("reveal_collect")
			finish()
		end)
	end

	task.spawn(function()
		if not skipped then
			for index, result in results do
				local scene = Instance.new("Frame")
				scene.Name = "Scene"
				scene.BackgroundTransparency = 1
				scene.Size = UDim2.fromScale(1, 1)
				scene.ZIndex = 3
				scene.Parent = stage
				revealOne(scene, result, index)
				if not skipped then
					waitForTap()
				end
				hoverPet = nil
				table.clear(spinners)
				scene:Destroy()
				if skipped or finished then
					break
				end
			end
		end
		if finished then
			return
		end
		if many or skipped then
			showSummary()
		else
			finish()
		end
	end)
end

return PetHatchReveal
