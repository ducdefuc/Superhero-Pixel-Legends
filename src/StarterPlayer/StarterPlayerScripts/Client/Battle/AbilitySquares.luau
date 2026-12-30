--!strict
-- The small slots on the top edge of the hero cards, one for each Mythic (or rarer) piece a hero
-- wears (none, and nothing showing, for a hero without one): its ability
-- (GearDefinitions.Ability; docs/GEAR_PLAN.md, "Abilities in battle"). Each shows the piece's picture
-- under a shade that drains as its cooldown runs, with the seconds left. Ready, it glows and can be
-- tapped (with AUTO the battle fires it by itself). The battle says where each timer is
-- (AbilityTimer) and the square counts down in between by itself, as the pet's tile does. The
-- ability's scene comes with build step 4 (G2, G3); for now the screen says its name over the hero.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BattleTypes = require(ReplicatedStorage.Features.Battle.BattleTypes)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type FighterInfo = BattleTypes.FighterInfo

local COLORS = SuperheroTheme.COLORS

-- A slot's side as a share of the card's width (about the ULT! badge's height). The row sits on the
-- card's top edge from its left corner (the ULT! badge is on the right), this far in and this far
-- down over the edge (pixels), with this gap between slots (the owner's sketch, 2026-12-13).
local SQUARE_SIZE = 0.11
local ROW_INSET = 6
local ROW_OVERLAP = 3
local SQUARE_GAP = 3
-- The pulse when an ability fires: how big, and how long each way.
local FIRE_PULSE = 1.25
local FIRE_PULSE_TIME = 0.12

type Square = {
	fighterId: number,
	slot: string,
	button: ImageButton,
	shade: Frame,
	seconds: TextLabel,
	stroke: UIStroke,
	-- The rim's color while it isn't ready (the piece's rarity).
	color: Color3,
	rarity: string?,
	scale: UIScale,
	-- Its cooldown; the seconds left when the battle last said, when (os.clock()) that was, and
	-- whether it was counting down then.
	cooldown: number,
	timer: number,
	timerAt: number,
	running: boolean,
	alive: boolean,
	-- What the seconds label shows now, so it's only set when it changes.
	shown: string,
}

export type Squares = {
	onTap: (fighterId: number, slot: string) -> (),
	-- Each hero's row (by fighter id), and every square.
	rows: { [number]: Frame },
	squares: { Square },
	speed: number,
	paused: boolean,
}

local AbilitySquares = {}

function AbilitySquares.new(onTap: (fighterId: number, slot: string) -> ()): Squares
	return { onTap = onTap, rows = {}, squares = {}, speed = 1, paused = false }
end

local function timeLeft(squares: Squares, square: Square, now: number): number
	if not square.running or squares.paused then
		return square.timer
	end
	return math.max(0, square.timer - (now - square.timerAt) * squares.speed)
end

-- Starts every countdown again from where it is now (the speed or pause changed).
local function rebase(squares: Squares)
	local now = os.clock()
	for _, square in squares.squares do
		square.timer = timeLeft(squares, square, now)
		square.timerAt = now
	end
end

local function buildSquare(
	squares: Squares,
	row: Frame,
	fighterId: number,
	view: BattleTypes.AbilityView,
	order: number
)
	local definition = GearDefinitions[view.gearId]
	local rarityColor = COLORS.Rarity[definition and definition.rarity or "Mythic"] or COLORS.Purple

	local button = Instance.new("ImageButton")
	button.Name = `Ability{view.slot}`
	button.LayoutOrder = order
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.Ink
	button.BackgroundTransparency = 0.15
	button.BorderSizePixel = 0
	button.Image = ""
	button.Size = UDim2.fromScale(SQUARE_SIZE, SQUARE_SIZE)
	button.SizeConstraint = Enum.SizeConstraint.RelativeXX
	button.ZIndex = 6
	button.Parent = row
	local card = row.Parent
	button.Interactable = card ~= nil and card:IsA("GuiObject") and card.Interactable
	button.Selectable = button.Interactable
	SuperheroTheme.corner(button, 3)
	local scale = Instance.new("UIScale")
	scale.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 1.5
	stroke.Parent = button

	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.86, 0.86)
	icon.ZIndex = 7
	icon.Parent = button
	MenuKit.showGear(icon, view.gearId)

	-- The shade drains from the top as the cooldown runs.
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.AnchorPoint = Vector2.new(0, 1)
	shade.Position = UDim2.fromScale(0, 1)
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = COLORS.Ink
	shade.BackgroundTransparency = 0.35
	shade.BorderSizePixel = 0
	shade.ZIndex = 8
	shade.Parent = button
	SuperheroTheme.corner(shade, 3)

	local seconds = SuperheroTheme.text(
		"Seconds",
		"",
		COLORS.White,
		UDim2.fromScale(0, 0.1),
		UDim2.fromScale(1, 0.8),
		button,
		{ strokeThickness = 1, zIndex = 9 }
	)

	local square: Square = {
		fighterId = fighterId,
		slot = view.slot,
		button = button,
		shade = shade,
		seconds = seconds,
		stroke = stroke,
		color = rarityColor,
		rarity = definition and definition.rarity,
		scale = scale,
		cooldown = math.max(view.cooldown, 0.1),
		timer = view.timer,
		timerAt = os.clock(),
		-- It counts down once the battle says so (AbilityTimer).
		running = false,
		alive = true,
		shown = "",
	}
	button.Activated:Connect(function()
		if button.Interactable and square.alive and timeLeft(squares, square, os.clock()) <= 0 then
			squares.onTap(square.fighterId, square.slot)
		end
	end)
	table.insert(squares.squares, square)
end

-- The team from a snapshot: a row of slots on each card that has abilities. `cardRoot` finds a
-- hero's card.
function AbilitySquares.load(squares: Squares, heroes: { FighterInfo }, cardRoot: (fighterId: number) -> GuiObject?)
	for _, row in squares.rows do
		row:Destroy()
	end
	table.clear(squares.rows)
	table.clear(squares.squares)
	for _, info in heroes do
		local views = info.abilities
		local card = cardRoot(info.id)
		if views == nil or #views == 0 or card == nil then
			continue
		end
		local row = Instance.new("Frame")
		row.Name = "AbilityRow"
		row.BackgroundTransparency = 1
		row.AnchorPoint = Vector2.new(0, 1)
		row.Position = UDim2.fromOffset(ROW_INSET, ROW_OVERLAP)
		row.Size = UDim2.fromScale(1, SQUARE_SIZE)
		row.SizeConstraint = Enum.SizeConstraint.RelativeXX
		row.ZIndex = 6
		row.Parent = card
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.HorizontalAlignment = Enum.HorizontalAlignment.Left
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Padding = UDim.new(0, SQUARE_GAP)
		list.Parent = row
		squares.rows[info.id] = row
		for order, view in views do
			buildSquare(squares, row, info.id, view, order)
		end
		AbilitySquares.setAlive(squares, info.id, info.hp > 0)
	end
end

local function squareFor(squares: Squares, fighterId: number, slot: string): Square?
	for _, square in squares.squares do
		if square.fighterId == fighterId and square.slot == slot then
			return square
		end
	end
	return nil
end

-- An ability's timer as the battle last said: seconds left, and whether it's counting down.
function AbilitySquares.setTimer(squares: Squares, fighterId: number, slot: string, timer: number, running: boolean)
	local square = squareFor(squares, fighterId, slot)
	if square then
		square.timer = timer
		square.timerAt = os.clock()
		square.running = running
	end
end

-- An ability fired: its square pulses once.
function AbilitySquares.fired(squares: Squares, fighterId: number, slot: string)
	local square = squareFor(squares, fighterId, slot)
	if square == nil then
		return
	end
	local info = TweenInfo.new(FIRE_PULSE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)
	square.scale.Scale = 1
	TweenService:Create(square.scale, info, { Scale = FIRE_PULSE }):Play()
end

-- A hero fell (its squares grey out) or got back up.
function AbilitySquares.setAlive(squares: Squares, fighterId: number, alive: boolean)
	for _, square in squares.squares do
		if square.fighterId == fighterId then
			square.alive = alive
			square.button.ImageTransparency = if alive then 0 else 0.5
		end
	end
end

function AbilitySquares.setSpeed(squares: Squares, speed: number)
	rebase(squares)
	squares.speed = speed
end

function AbilitySquares.setPaused(squares: Squares, paused: boolean)
	rebase(squares)
	squares.paused = paused
end

-- Each frame: the shades and seconds, and a glow on the ready squares.
function AbilitySquares.animate(squares: Squares, now: number)
	local glow = 0.5 + 0.5 * math.sin(now * 6)
	for _, square in squares.squares do
		local left = timeLeft(squares, square, now)
		local ready = left <= 0 and square.alive
		local share = if square.alive then math.clamp(left / square.cooldown, 0, 1) else 1
		square.shade.Size = UDim2.fromScale(1, share)
		local text = if not square.alive then "" elseif ready then "" else tostring(math.ceil(left))
		if text ~= square.shown then
			square.shown = text
			square.seconds.Text = text
		end
		if ready then
			SuperheroTheme.rarityStroke(square.stroke, nil, COLORS.GoldLight)
			square.stroke.Thickness = 1.5 + glow
		else
			SuperheroTheme.rarityStroke(square.stroke, square.rarity, square.color)
			square.stroke.Thickness = 1.5
		end
	end
end

return AbilitySquares
