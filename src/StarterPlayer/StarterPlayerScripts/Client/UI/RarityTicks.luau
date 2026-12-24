--!strict
-- MULTI SELL's rarity row, the same in the Pets menu and the BAG's GEAR tab: one button per rarity
-- with a tick box and how many there are to sell. A tap ticks all of that rarity, or unticks them.
-- The menu keeps the ticks: it gets the tap (`onTap`) and says what each button shows (`show`).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.SuperheroTheme)

type ButtonPalette = SuperheroTheme.ButtonPalette

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices

local GAP = 0.012

local function palette(name: string): ButtonPalette
	return {
		top = COLORS.White,
		mid = COLORS.White,
		deep = COLORS.Ink,
		text = COLORS.White,
		slice = SLICES.Buttons[name],
	}
end
local PALETTES: { [string]: ButtonPalette } = {
	Rare = palette("Cobalt"),
	Epic = palette("Purple"),
	Legendary = palette("Gold"),
	Mythic = palette("Crimson"),
	Secret = palette("Purple"),
	Divine = palette("Cyan"),
}
-- A rarity with nothing to sell.
local NONE: ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.Muted,
	slice = SLICES.Buttons.Slate,
}

type Chip = {
	button: SuperheroTheme.ArcadeButton,
	outline: Frame,
	box: Frame,
	tick: ImageLabel,
	count: TextLabel,
}

export type RarityTicks = {
	root: Frame,
	chips: { [string]: Chip },
}

local RarityTicks = {}

-- The rarities, most often sold first.
RarityTicks.ORDER = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" }

-- The row, hidden until the menu shows it (`root.Visible`).
function RarityTicks.create(parent: Frame, position: UDim2, size: UDim2, onTap: (rarity: string) -> ()): RarityTicks
	local row = Instance.new("Frame")
	row.Name = "RarityRow"
	row.BackgroundTransparency = 1
	row.Position = position
	row.Size = size
	row.Visible = false
	row.ZIndex = 6
	row.Parent = parent
	local chips: { [string]: Chip } = {}
	local width = (1 - GAP * (#RarityTicks.ORDER - 1)) / #RarityTicks.ORDER
	for index, rarity in RarityTicks.ORDER do
		local button = SuperheroTheme.arcadeButton({
			name = rarity,
			text = string.upper(rarity),
			position = UDim2.fromScale((index - 1) * (width + GAP), 0),
			size = UDim2.fromScale(width, 1),
			parent = row,
			palette = PALETTES[rarity],
			zIndex = 6,
		})
		button.label.Position = UDim2.fromScale(0.07, 0.09)
		button.label.Size = UDim2.fromScale(0.86, 0.3)
		if rarity == "Secret" then
			-- Black into purple, as Secret is everywhere else (and unlike Epic's plain purple).
			SuperheroTheme.gradient(button.face, Color3.fromRGB(70, 48, 96), Color3.fromRGB(226, 176, 255), 0)
		end
		-- The same tick box the tiles have, so it reads as "tick all of these".
		local box = Instance.new("Frame")
		box.Name = "Box"
		box.AnchorPoint = Vector2.new(0, 0.5)
		box.Position = UDim2.fromScale(0.13, 0.62)
		box.Size = UDim2.fromScale(0.27, 0.27)
		box.SizeConstraint = Enum.SizeConstraint.RelativeYY
		box.BorderSizePixel = 0
		box.ZIndex = 4
		box.Parent = button.face
		SuperheroTheme.corner(box, 2)
		SuperheroTheme.stroke(box, COLORS.White, 1.4)
		local tick =
			SuperheroTheme.icon("Tick", UiIcons.Check, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.9, 0.9), box, true)
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.ZIndex = 5
		local count = SuperheroTheme.text(
			"Count",
			"",
			COLORS.White,
			UDim2.fromScale(0.36, 0.47),
			UDim2.fromScale(0.54, 0.3),
			button.face,
			{ strokeThickness = 1.6, zIndex = 4 }
		)
		local outline = Instance.new("Frame")
		outline.Name = "Outline"
		outline.BackgroundTransparency = 1
		outline.Size = UDim2.fromScale(1, 1)
		outline.Visible = false
		outline.ZIndex = 6
		outline.Parent = button.face
		SuperheroTheme.corner(outline, 4)
		SuperheroTheme.stroke(outline, COLORS.White, 2.5)
		chips[rarity] = { button = button, outline = outline, box = box, tick = tick, count = count }
		button.root.Activated:Connect(function()
			onTap(rarity)
		end)
	end
	return { root = row, chips = chips }
end

-- One rarity's button: `count` things to sell, ticked and outlined when they all are (`ticked`), and
-- grey with none to sell or while a sale waits for the server (`busy`).
function RarityTicks.show(ticks: RarityTicks, rarity: string, count: number, ticked: boolean, busy: boolean)
	local chip = ticks.chips[rarity]
	local some = count > 0
	local lit = some and not busy
	chip.button.setPalette(if lit then PALETTES[rarity] else NONE)
	chip.button.face.ImageColor3 = if lit then Color3.fromRGB(242, 242, 248) else Color3.fromRGB(184, 188, 204)
	chip.outline.Visible = ticked
	chip.box.BackgroundColor3 = if ticked then COLORS.Crimson else COLORS.Ink
	chip.box.Visible = some
	chip.tick.Visible = ticked
	chip.count.Text = if some then `ALL {count}` else "NONE"
	chip.count.TextColor3 = if some then COLORS.White else COLORS.Muted
	chip.count.Position = UDim2.fromScale(if some then 0.36 else 0.1, 0.48)
	chip.count.Size = UDim2.fromScale(if some then 0.54 else 0.8, 0.28)
end

return RarityTicks
