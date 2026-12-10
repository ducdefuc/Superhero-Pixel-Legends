--!strict
-- The hatch reveal, in Codex's look (docs/PET_CONCEPTS.md, Part A "Eggs" and Part C "Eggs"):
-- 1. The rarity's egg drops onto a small comic-halftone pedestal and its glow lights the pedestal.
-- 2. It rocks twice. Mythic's flame flares behind the shell as its seams brighten, and Secret's
--    orbit spins around it.
-- 3. It cracks from the paw mark, with the rarity's effect: Rare blue chips burst, Epic purple
--    shards fan out, Legendary's crown jewel flashes, Mythic's flame flares, Secret's orbit breaks
--    into squares that scatter, and Divine's galaxy spins open as its wings swing out.
-- 4. The rarity is stamped at the crack (RARE to DIVINE!!!!), the pet appears in its second idle
--    pose, and its grade shows beside its name.
-- HATCH x10 plays the eggs one by one, faster, with SKIP, then shows all ten.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local PetDefinitions = require(ReplicatedStorage.Features.Pets.PetDefinitions)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PetTypes = require(ReplicatedStorage.Features.Pets.PetTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type HatchResult = PetTypes.HatchResult

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices
local GRADE_COLORS = MenuKit.GRADE_COLORS
local ROLE_COLORS = MenuKit.PET_ROLE_COLORS

-- The stage, in shares of the screen's height (sizes) and of the screen (places): where the
-- pedestal's top is, how tall an egg is, and how tall a pet's picture is at most.
local PEDESTAL_Y = 0.66
local EGG_HEIGHT = 0.34
local PET_HEIGHT = 0.34
local PET_WIDTH = 0.6
-- Where the crack is, from the egg's top down: the paw mark.
local CRACK_AT = 0.5
-- HATCH x10's eggs play this much faster.
local MANY_PACE = 0.65
local SUMMARY_COLUMNS = 5
-- Rarities that shake the screen and tint the backdrop while the egg rocks.
local BIG_RARITIES: { [string]: boolean } = { Legendary = true, Mythic = true, Secret = true, Divine = true }

local PetHatchReveal = {}

-- An image sized by the screen's height: `height` tall, as wide as its picture.
local function image(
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
	made.Size = UDim2.fromScale(height * art.size.X / art.size.Y, height)
	made.ZIndex = zIndex
	made.Parent = parent
	return made
end

local function tween(
	object: Instance,
	seconds: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
): Tween
	local made = TweenService:Create(
		object,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		goal
	)
	made:Play()
	return made
end

local function popScale(object: GuiObject, seconds: number, from: number, to: number)
	local scale = object:FindFirstChildOfClass("UIScale")
	if scale == nil then
		local made = Instance.new("UIScale")
		made.Parent = object
		scale = made
	end
	local uiScale = scale :: UIScale
	uiScale.Scale = from
	tween(uiScale, seconds, { Scale = to }, Enum.EasingStyle.Back)
end

-- Square pixel sparks bursting out of `center` in the rarity's colors.
local function sparks(
	parent: Instance,
	center: Vector2,
	colors: { Color3 },
	count: number,
	reach: number,
	zIndex: number
)
	for index = 1, count do
		local angle = (index - 1) * (math.pi * 2 / count) + (math.random() - 0.5) * 0.4
		local distance = reach * (0.6 + math.random() * 0.6)
		local spark = Instance.new("Frame")
		spark.Name = "Spark"
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Position = UDim2.fromScale(center.X, center.Y)
		local size = if index % 4 == 0 then 9 elseif index % 2 == 0 then 6 else 4
		spark.Size = UDim2.fromOffset(size, size)
		spark.BackgroundColor3 = colors[(index % #colors) + 1]
		spark.BorderSizePixel = 0
		spark.ZIndex = zIndex
		spark.Parent = parent
		local seconds = 0.45 + math.random() * 0.3
		tween(spark, seconds, {
			-- Across the screen's width, so a step across is wider than one up: squeeze it.
			Position = UDim2.fromScale(
				center.X + math.cos(angle) * distance * 0.6,
				center.Y + math.sin(angle) * distance
			),
			Size = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 1,
		}, Enum.EasingStyle.Quart)
		task.delay(seconds + 0.05, spark.Destroy, spark)
	end
end

local function shockwave(parent: Instance, center: Vector2, color: Color3, from: number, to: number, zIndex: number)
	local ring = Instance.new("ImageLabel")
	ring.Name = "Shockwave"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(center.X, center.Y)
	ring.SizeConstraint = Enum.SizeConstraint.RelativeYY
	ring.Size = UDim2.fromScale(from, from)
	ring.BackgroundTransparency = 1
	ring.Image = UiIcons.ShockwaveRing
	ring.ImageColor3 = color
	ring.ResampleMode = Enum.ResamplerMode.Pixelated
	ring.ScaleType = Enum.ScaleType.Fit
	ring.ZIndex = zIndex
	ring.Parent = parent
	tween(ring, 0.55, { Size = UDim2.fromScale(to, to), ImageTransparency = 1, Rotation = 24 }, Enum.EasingStyle.Quart)
	task.delay(0.6, ring.Destroy, ring)
end

-- Copies of a piece flying out of `center` along `directions` (x, y in shares of the screen's
-- height), turning and fading.
local function burst(
	parent: Instance,
	art: SpriteSheets.Image,
	height: number,
	center: Vector2,
	directions: { Vector2 },
	seconds: number,
	zIndex: number
)
	for index, direction in directions do
		local piece = image("Burst", art, height, parent, zIndex)
		piece.Position = UDim2.fromScale(center.X, center.Y)
		piece.Rotation = math.random(-20, 20)
		piece.ImageTransparency = 0
		popScale(piece, 0.18, 0.3, 1)
		tween(piece, seconds, {
			Position = UDim2.fromScale(center.X + direction.X * 0.56, center.Y + direction.Y),
			Rotation = piece.Rotation + (if index % 2 == 0 then 70 else -70),
			ImageTransparency = 1,
		}, Enum.EasingStyle.Quart)
		task.delay(seconds + 0.05, piece.Destroy, piece)
	end
end

-- The comic pedestal the eggs sit on: a lit top and a halftone front.
local function buildPedestal(parent: Instance): (Frame, Frame)
	local pedestal = Instance.new("Frame")
	pedestal.Name = "Pedestal"
	pedestal.BackgroundTransparency = 1
	pedestal.AnchorPoint = Vector2.new(0.5, 0)
	pedestal.Position = UDim2.fromScale(0.5, PEDESTAL_Y - 0.022)
	pedestal.SizeConstraint = Enum.SizeConstraint.RelativeYY
	pedestal.Size = UDim2.fromScale(0.44, 0.12)
	pedestal.ZIndex = 2
	pedestal.Parent = parent

	local front = Instance.new("Frame")
	front.Name = "Front"
	front.BackgroundColor3 = COLORS.White
	front.BorderSizePixel = 0
	front.Position = UDim2.fromScale(0.06, 0.32)
	front.Size = UDim2.fromScale(0.88, 0.62)
	front.ClipsDescendants = true
	front.ZIndex = 3
	front.Parent = pedestal
	SuperheroTheme.corner(front, 4)
	SuperheroTheme.triGradient(front, COLORS.Steel, COLORS.SteelDeep, COLORS.Inset)
	SuperheroTheme.stroke(front, COLORS.Ink, 2.5)
	-- Comic halftone: rows of dots, bigger toward the bottom.
	for row = 0, 3 do
		for column = 0, 15 do
			local dot = Instance.new("Frame")
			dot.Name = "Dot"
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.fromScale((column + 0.5 + (row % 2) * 0.5) / 16, 0.2 + row * 0.22)
			local size = 2 + row
			dot.Size = UDim2.fromOffset(size, size)
			dot.BackgroundColor3 = COLORS.White
			dot.BackgroundTransparency = 0.78
			dot.BorderSizePixel = 0
			dot.ZIndex = 4
			dot.Parent = front
		end
	end

	local top = Instance.new("Frame")
	top.Name = "Top"
	top.BackgroundColor3 = COLORS.White
	top.BorderSizePixel = 0
	top.Size = UDim2.fromScale(1, 0.4)
	top.ZIndex = 5
	top.Parent = pedestal
	local topCorner = Instance.new("UICorner")
	topCorner.CornerRadius = UDim.new(0.5, 0)
	topCorner.Parent = top
	SuperheroTheme.gradient(top, COLORS.SteelLight, COLORS.Steel, 90)
	SuperheroTheme.stroke(top, COLORS.Ink, 2.5)
	return pedestal, top
end

-- Plays the reveal for `results` on `layer`, then calls onDone.
function PetHatchReveal.play(layer: Frame, results: { HatchResult }, onDone: () -> ())
	if #results == 0 then
		onDone()
		return
	end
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

	local backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	backdrop.BackgroundColor3 = COLORS.Ink
	backdrop.BackgroundTransparency = 0.08
	backdrop.BorderSizePixel = 0
	backdrop.AnchorPoint = Vector2.new(0.5, 0.5)
	backdrop.Position = UDim2.fromScale(0.5, 0.5)
	backdrop.Size = UDim2.fromScale(3, 3)
	backdrop.ZIndex = 0
	backdrop.Parent = root
	-- The rarity's light filling the backdrop while a big egg rocks.
	local tint = Instance.new("Frame")
	tint.Name = "Tint"
	tint.BackgroundColor3 = COLORS.White
	tint.BackgroundTransparency = 1
	tint.BorderSizePixel = 0
	tint.AnchorPoint = Vector2.new(0.5, 0.5)
	tint.Position = UDim2.fromScale(0.5, 0.5)
	tint.Size = UDim2.fromScale(3, 3)
	tint.ZIndex = 0
	tint.Parent = root

	local stage = Instance.new("Frame")
	stage.Name = "Stage"
	stage.BackgroundTransparency = 1
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	stage.Position = UDim2.fromScale(0.5, 0.5)
	stage.Size = UDim2.fromScale(1, 1)
	stage.ZIndex = 2
	stage.Parent = root

	local pedestal, pedestalTop = buildPedestal(stage)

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
		if many then `HATCHING {#results} EGGS` else "HATCHING!",
		COLORS.GoldLight,
		UDim2.fromScale(0.5, 0.03),
		UDim2.fromScale(0.5, 0.065),
		root,
		{ strokeThickness = 2.6, zIndex = 12 }
	)
	title.AnchorPoint = Vector2.new(0.5, 0)

	local hint = SuperheroTheme.text(
		"Hint",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.5, 0.94),
		UDim2.fromScale(0.56, 0.042),
		root,
		{ strokeThickness = 1.6, zIndex = 12 }
	)
	hint.AnchorPoint = Vector2.new(0.5, 0)

	local tapped = Instance.new("BindableEvent")
	local skipped = false
	local waitingForTap = false
	local finished = false

	local skipButton = SuperheroTheme.arcadeButton({
		name = "Skip",
		text = "SKIP",
		position = UDim2.fromScale(0.975, 0.026),
		size = UDim2.fromScale(0.105, 0.068),
		anchor = Vector2.new(1, 0),
		parent = root,
		palette = {
			top = COLORS.SlateLight,
			mid = COLORS.Slate,
			deep = COLORS.SlateDeep,
			text = COLORS.White,
			slice = SLICES.Buttons.Slate,
		},
		zIndex = 14,
	})
	skipButton.root.Visible = many
	skipButton.root.Activated:Connect(function()
		skipped = true
		tapped:Fire()
	end)
	root.Activated:Connect(function()
		if waitingForTap then
			tapped:Fire()
		end
	end)

	-- What moves every frame: the pet's hover, the galaxy and orbit spinning, the screen shaking.
	local hoverPet: ImageLabel? = nil
	local spinners: { ImageLabel } = {}
	local shakeAmount = 0
	local shakeEnd = 0
	local started = os.clock()
	local animating = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local elapsed = now - started
		local pet = hoverPet
		if pet and pet.Parent then
			pet.Position = UDim2.fromScale(0.5, PEDESTAL_Y - 0.012 + math.sin(elapsed * 2.6) * 0.01)
		end
		for _, spinner in spinners do
			if spinner.Parent then
				spinner.Rotation += 1.6
			end
		end
		if now < shakeEnd then
			local left = math.clamp((shakeEnd - now) / 0.35, 0, 1)
			local amount = shakeAmount * left
			stage.Position = UDim2.new(0.5, (math.random() * 2 - 1) * amount, 0.5, (math.random() * 2 - 1) * amount)
		else
			shakeAmount = 0
			stage.Position = UDim2.fromScale(0.5, 0.5)
		end
	end)
	local function shake(amount: number, seconds: number)
		shakeAmount = math.max(shakeAmount, amount)
		shakeEnd = math.max(shakeEnd, os.clock() + seconds)
	end

	-- Waits `seconds` (faster for HATCH x10). False if SKIP was tapped meanwhile.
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

	-- One egg, from the drop to the pet. Returns early (and the scene is thrown away) on SKIP.
	local function revealOne(scene: Frame, result: HatchResult, index: number)
		local definition = PetDefinitions[result.petId]
		local rarity = if definition then definition.rarity else "Rare"
		local eggArt = SpriteSheets.eggs.rarities[rarity] or SpriteSheets.eggs.rarities.Rare
		local color = COLORS.Rarity[rarity] or COLORS.Steel
		local big = BIG_RARITIES[rarity] == true
		local crack = Vector2.new(0.5, PEDESTAL_Y - EGG_HEIGHT * (1 - CRACK_AT))
		local function pieceHeight(name: string): number
			return EGG_HEIGHT * (eggArt.pieceHeights[name] or 0.2)
		end

		hint.Text = ""
		pedestalTop.BackgroundColor3 = COLORS.White
		tint.BackgroundColor3 = color

		-- 1. The egg drops onto the pedestal, and its glow lights the pedestal.
		local egg = image("Egg", eggArt.egg, EGG_HEIGHT, scene, 6)
		egg.AnchorPoint = Vector2.new(0.5, 1)
		egg.Position = UDim2.fromScale(0.5, -0.05)
		tween(egg, 0.5 * pace, { Position = UDim2.fromScale(0.5, PEDESTAL_Y) }, Enum.EasingStyle.Bounce)

		-- On the pedestal's top, under the egg.
		local glow = image("Glow", eggArt.pieces.glow, pieceHeight("glow"), scene, 5)
		glow.Position = UDim2.fromScale(0.5, PEDESTAL_Y - 0.004)
		glow.ImageTransparency = 1
		if not pause(0.42) then
			return
		end
		shake(3, 0.15)
		tween(glow, 0.3 * pace, { ImageTransparency = 0 })
		tween(pedestalTop, 0.3 * pace, { BackgroundColor3 = color:Lerp(COLORS.White, 0.45) })

		-- Before the crack: Mythic's flame grows behind the shell, Secret's orbit spins around it.
		local flame: ImageLabel? = nil
		local orbit: ImageLabel? = nil
		if eggArt.pieces.flame then
			local made = image("Flame", eggArt.pieces.flame, pieceHeight("flame"), scene, 5)
			made.AnchorPoint = Vector2.new(0.5, 1)
			made.Position = UDim2.fromScale(0.5, crack.Y)
			made.ImageTransparency = 0.2
			popScale(made, 0.9 * pace, 0, 1.6)
			flame = made
		end
		if eggArt.pieces.orbit then
			local made = image("Orbit", eggArt.pieces.orbit, pieceHeight("orbit"), scene, 7)
			made.Position = UDim2.fromScale(0.5, crack.Y)
			popScale(made, 0.3 * pace, 0, 1.5)
			table.insert(spinners, made)
			orbit = made
		end
		if not pause(0.3) then
			return
		end

		-- 2. It rocks twice (harder, with the screen shaking, for a big rarity).
		local lean = if big then 18 else 13
		for rock = 1, 2 do
			if big then
				shake(4 + rock * 2, 0.4)
				tween(tint, 0.2 * pace, { BackgroundTransparency = 0.82 - rock * 0.06 })
			end
			if flame then
				-- The seams brighten as the flame grows.
				egg.ImageColor3 = Color3.fromRGB(255, 225, 190):Lerp(COLORS.White, 1 - rock * 0.5)
			end
			tween(egg, 0.1 * pace, { Rotation = -lean })
			if not pause(0.1) then
				return
			end
			tween(egg, 0.12 * pace, { Rotation = lean })
			if not pause(0.12) then
				return
			end
			tween(egg, 0.1 * pace, { Rotation = 0 })
			if not pause(if rock == 1 then 0.42 else 0.22) then
				return
			end
		end

		-- 3. It cracks from the paw mark.
		flash.BackgroundTransparency = if big then 0.05 else 0.35
		tween(flash, 0.4, { BackgroundTransparency = 1 })
		tween(tint, 0.6, { BackgroundTransparency = 1 })
		shake(if big then 12 else 6, 0.35)
		shockwave(scene, crack, color, 0.05, if big then 0.9 else 0.6, 9)
		sparks(scene, crack, { color, COLORS.White, color:Lerp(COLORS.White, 0.5) }, if big then 26 else 16, 0.3, 10)
		popScale(egg, 0.12, 1.12, 0.2)
		tween(egg, 0.16, { ImageTransparency = 1 })
		task.delay(0.2, egg.Destroy, egg)

		local pieces = eggArt.pieces
		if pieces.shards then
			-- Rare's chips burst every way, Epic's shards fan out upward.
			local directions = if rarity == "Epic"
				then {
					Vector2.new(-0.24, -0.2),
					Vector2.new(-0.1, -0.3),
					Vector2.new(0.1, -0.3),
					Vector2.new(0.24, -0.2),
				}
				else {
					Vector2.new(-0.26, -0.12),
					Vector2.new(0.26, -0.12),
					Vector2.new(-0.18, 0.1),
					Vector2.new(0.18, 0.1),
					Vector2.new(0, -0.26),
				}
			burst(scene, pieces.shards, pieceHeight("shards"), crack, directions, 0.7, 9)
		end
		if pieces.flash then
			local made = image("CrownFlash", pieces.flash, pieceHeight("flash"), scene, 9)
			made.Position = UDim2.fromScale(crack.X, crack.Y)
			popScale(made, 0.25, 0, 2.2)
			tween(made, 0.6, { Rotation = 45 })
			task.delay(0.35, function()
				tween(made, 0.35, { ImageTransparency = 1 })
			end)
			task.delay(0.75, made.Destroy, made)
		end
		local currentFlame = flame
		if currentFlame then
			popScale(currentFlame, 0.2, 1.6, 2.4)
			tween(currentFlame, 0.6, { ImageTransparency = 1 })
			task.delay(0.65, currentFlame.Destroy, currentFlame)
		end
		local currentOrbit = orbit
		if currentOrbit and pieces.squares then
			-- The orbit breaks into squares that scatter.
			currentOrbit:Destroy()
			burst(scene, pieces.squares, pieceHeight("squares"), crack, {
				Vector2.new(-0.28, -0.16),
				Vector2.new(0.28, -0.16),
				Vector2.new(-0.22, 0.12),
				Vector2.new(0.22, 0.12),
				Vector2.new(0, -0.3),
			}, 0.8, 9)
			sparks(scene, crack, { color, COLORS.EmeraldLight }, 12, 0.36, 10)
		end
		if pieces.galaxy then
			-- The galaxy spins open from the shell's middle and the wings swing out beside it; they
			-- stay behind the pet.
			local galaxy = image("Galaxy", pieces.galaxy, pieceHeight("galaxy"), scene, 4)
			galaxy.Position = UDim2.fromScale(crack.X, crack.Y)
			popScale(galaxy, 0.45, 0, 2.6)
			table.insert(spinners, galaxy)
			local wingHeight = pieceHeight("leftWing")
			for side, name in { "leftWing", "rightWing" } do
				local art = pieces[name]
				if art then
					local direction = if side == 1 then -1 else 1
					local wing = image("Wing", art, wingHeight, scene, 4)
					wing.Position = UDim2.fromScale(crack.X, crack.Y)
					wing.Rotation = direction * -40
					popScale(wing, 0.4, 0.3, 2.2)
					tween(wing, 0.5, {
						Position = UDim2.fromScale(crack.X + direction * 0.13, crack.Y - 0.03),
						Rotation = 0,
					}, Enum.EasingStyle.Back)
				end
			end
		end

		-- 4. The rarity is stamped at the crack and the pet appears.
		local stamp = SuperheroTheme.text(
			"Stamp",
			MenuKit.RARITY_STAMPS[rarity] or string.upper(rarity),
			color:Lerp(COLORS.White, 0.15),
			UDim2.fromScale(crack.X, crack.Y),
			UDim2.fromScale(0.5, 0.11),
			scene,
			{ strokeThickness = 3.2, zIndex = 12 }
		)
		stamp.AnchorPoint = Vector2.new(0.5, 0.5)
		stamp.Rotation = -7
		popScale(stamp, 0.22, 2.4, 1)

		local art = SpriteSheets.pets[result.petId]
		if art then
			local height = PET_HEIGHT
			local width = height * art.picture.size.X / art.picture.size.Y
			if width > PET_WIDTH then
				height *= PET_WIDTH / width
			end
			local pet = image("Pet", art.picture, height, scene, 8)
			pet.AnchorPoint = Vector2.new(0.5, 1)
			pet.Position = UDim2.fromScale(0.5, PEDESTAL_Y - 0.012)
			popScale(pet, 0.32, 0, 1)
			hoverPet = pet
		end
		if not pause(0.45) then
			return
		end
		tween(stamp, 0.3, { Position = UDim2.fromScale(0.5, 0.2), Rotation = -4 }, Enum.EasingStyle.Back)

		-- The name with the grade beside it, the rarity and role, and the passive.
		local grade = PetStats.grade(result.quality)
		local textSize = math.max(math.floor(root.AbsoluteSize.Y * 0.056), 14)
		local nameRow = Instance.new("Frame")
		nameRow.Name = "NameRow"
		nameRow.BackgroundTransparency = 1
		nameRow.AnchorPoint = Vector2.new(0.5, 0)
		nameRow.Position = UDim2.fromScale(0.5, PEDESTAL_Y + 0.105)
		nameRow.Size = UDim2.new(1, 0, 0, textSize + 8)
		nameRow.ZIndex = 12
		nameRow.Parent = scene
		local rowLayout = Instance.new("UIListLayout")
		rowLayout.FillDirection = Enum.FillDirection.Horizontal
		rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		rowLayout.Padding = UDim.new(0, math.floor(textSize * 0.4))
		rowLayout.Parent = nameRow

		local nameLabel = SuperheroTheme.text(
			"Name",
			string.upper(if definition then definition.name else result.petId),
			COLORS.White,
			UDim2.new(),
			UDim2.fromOffset(0, textSize + 8),
			nameRow,
			{ strokeThickness = 2.6, zIndex = 12 }
		)
		nameLabel.TextScaled = false
		nameLabel.TextSize = textSize
		nameLabel.AutomaticSize = Enum.AutomaticSize.X

		local gradeChip = Instance.new("Frame")
		gradeChip.Name = "Grade"
		gradeChip.BackgroundColor3 = GRADE_COLORS[grade]
		gradeChip.BorderSizePixel = 0
		gradeChip.Size = UDim2.fromOffset(textSize + 12, textSize + 8)
		gradeChip.Rotation = -6
		gradeChip.ZIndex = 12
		gradeChip.Parent = nameRow
		SuperheroTheme.corner(gradeChip, 3)
		SuperheroTheme.stroke(gradeChip, COLORS.Ink, 2.4)
		SuperheroTheme.text(
			"Letter",
			grade,
			COLORS.White,
			UDim2.fromScale(0.1, 0.08),
			UDim2.fromScale(0.8, 0.84),
			gradeChip,
			{ strokeThickness = 2, zIndex = 13 }
		)
		popScale(gradeChip, 0.3, 0, 1)

		if definition then
			local roleColor = ROLE_COLORS[definition.role] or COLORS.OffWhite
			local info = SuperheroTheme.text(
				"Info",
				table.concat({
					`<font color="#{color:ToHex()}">{string.upper(rarity)}</font>`,
					`<font color="#{roleColor:ToHex()}">{string.upper(definition.role)}</font>`,
				}, "   "),
				COLORS.OffWhite,
				UDim2.fromScale(0.5, PEDESTAL_Y + 0.185),
				UDim2.fromScale(0.5, 0.036),
				scene,
				{ strokeThickness = 1.6, zIndex = 12 }
			)
			info.AnchorPoint = Vector2.new(0.5, 0)
			info.RichText = true
			local passive = SuperheroTheme.text(
				"Passive",
				`TEAM: {PetStats.describePassive(result.petId, result.quality)}`,
				COLORS.EmeraldLight,
				UDim2.fromScale(0.5, PEDESTAL_Y + 0.228),
				UDim2.fromScale(0.6, 0.032),
				scene,
				{ strokeThickness = 1.5, zIndex = 12 }
			)
			passive.AnchorPoint = Vector2.new(0.5, 0)
		end
		if result.equipped then
			local tag = SuperheroTheme.text(
				"Equipped",
				"EQUIPPED!",
				COLORS.EmeraldLight,
				UDim2.fromScale(0.5, 0.27),
				UDim2.fromScale(0.24, 0.05),
				scene,
				{ strokeThickness = 2.2, zIndex = 12 }
			)
			tag.AnchorPoint = Vector2.new(0.5, 0)
			popScale(tag, 0.3, 0, 1)
		end

		hint.Text = if many then `{index} / {#results}   TAP FOR NEXT EGG` else "TAP TO CONTINUE"
	end

	-- HATCH x10's lineup: every pet's portrait, grade and name.
	local function showSummary()
		skipButton.root.Visible = false
		hoverPet = nil
		table.clear(spinners)
		pedestal.Visible = false
		title.Text = "HATCH RESULTS"
		hint.Text = ""

		local columns = math.min(#results, SUMMARY_COLUMNS)
		local rows = math.ceil(#results / SUMMARY_COLUMNS)
		local cardW = 0.16
		local cardH = 0.33
		local gapX = 0.014
		local gapY = 0.03
		local top = 0.48 - (rows * cardH + (rows - 1) * gapY) / 2
		for index, result in results do
			local definition = PetDefinitions[result.petId]
			local rarity = if definition then definition.rarity else "Rare"
			local color = COLORS.Rarity[rarity] or COLORS.Steel
			local grade = PetStats.grade(result.quality)
			local row = (index - 1) // SUMMARY_COLUMNS
			local column = (index - 1) % SUMMARY_COLUMNS
			local inRow = math.min(#results - row * SUMMARY_COLUMNS, columns)
			local left = 0.5 - (inRow * cardW + (inRow - 1) * gapX) / 2

			local card = Instance.new("Frame")
			card.Name = `Card{index}`
			card.AnchorPoint = Vector2.new(0.5, 0.5)
			card.Position =
				UDim2.fromScale(left + column * (cardW + gapX) + cardW / 2, top + row * (cardH + gapY) + cardH / 2)
			card.Size = UDim2.fromScale(cardW, cardH)
			card.BackgroundColor3 = COLORS.White
			card.BorderSizePixel = 0
			card.ZIndex = 6
			card.Parent = stage
			SuperheroTheme.corner(card, 5)
			SuperheroTheme.gradient(card, color:Lerp(COLORS.White, 0.3), color:Lerp(COLORS.Ink, 0.45), 90)
			SuperheroTheme.stroke(card, COLORS.Ink, 2.5)

			local plate = Instance.new("Frame")
			plate.Name = "Plate"
			plate.BackgroundColor3 = COLORS.White
			plate.BorderSizePixel = 0
			plate.Position = UDim2.fromOffset(4, 4)
			plate.Size = UDim2.new(1, -8, 1, -8)
			plate.ClipsDescendants = true
			plate.ZIndex = 7
			plate.Parent = card
			SuperheroTheme.corner(plate, 4)
			SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)

			local art = SpriteSheets.pets[result.petId]
			if art then
				local portrait = SuperheroTheme.icon(
					"Portrait",
					art.portrait.image,
					UDim2.fromScale(0.5, 0.42),
					UDim2.fromScale(0.86, 0.6),
					plate,
					true
				)
				portrait.AnchorPoint = Vector2.new(0.5, 0.5)
				portrait.ZIndex = 8
			end

			local gradeChip = Instance.new("Frame")
			gradeChip.Name = "Grade"
			gradeChip.Position = UDim2.fromScale(0.05, 0.03)
			gradeChip.Size = UDim2.fromScale(0.28, 0.17)
			gradeChip.BackgroundColor3 = GRADE_COLORS[grade]
			gradeChip.BorderSizePixel = 0
			gradeChip.ZIndex = 9
			gradeChip.Parent = plate
			SuperheroTheme.corner(gradeChip, 2)
			SuperheroTheme.stroke(gradeChip, COLORS.Ink, 1.6)
			SuperheroTheme.text(
				"Letter",
				grade,
				COLORS.White,
				UDim2.fromScale(0.08, 0.06),
				UDim2.fromScale(0.84, 0.88),
				gradeChip,
				{ strokeThickness = 1.6, zIndex = 10 }
			)

			SuperheroTheme.text(
				"Rarity",
				string.upper(rarity),
				color:Lerp(COLORS.White, 0.2),
				UDim2.fromScale(0.05, 0.72),
				UDim2.fromScale(0.9, 0.1),
				plate,
				{ strokeThickness = 1.4, zIndex = 9 }
			)
			SuperheroTheme.text(
				"Name",
				string.upper(if definition then definition.name else result.petId),
				COLORS.White,
				UDim2.fromScale(0.05, 0.84),
				UDim2.fromScale(0.9, 0.12),
				plate,
				{ strokeThickness = 1.5, zIndex = 9 }
			)
			if result.equipped then
				local tag = SuperheroTheme.text(
					"Equipped",
					"EQUIPPED",
					COLORS.EmeraldLight,
					UDim2.fromScale(0.5, -0.06),
					UDim2.fromScale(0.9, 0.1),
					card,
					{ strokeThickness = 1.8, zIndex = 11 }
				)
				tag.AnchorPoint = Vector2.new(0.5, 0)
			end

			local scale = Instance.new("UIScale")
			scale.Scale = 0
			scale.Parent = card
			TweenService:Create(
				scale,
				TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, (index - 1) * 0.05),
				{ Scale = 1 }
			):Play()
		end

		local continueButton = SuperheroTheme.arcadeButton({
			name = "Continue",
			text = "CONTINUE",
			position = UDim2.fromScale(0.5, 0.9),
			size = UDim2.fromScale(0.2, 0.08),
			anchor = Vector2.new(0.5, 0.5),
			parent = root,
			palette = {
				top = COLORS.GoldLight,
				mid = COLORS.Gold,
				deep = COLORS.GoldDeep,
				text = COLORS.White,
				slice = SLICES.Buttons.Gold,
			},
			zIndex = 14,
		})
		continueButton.root.Activated:Connect(finish)
	end

	task.spawn(function()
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
		if finished then
			return
		end
		if many then
			showSummary()
		else
			finish()
		end
	end)
end

return PetHatchReveal
