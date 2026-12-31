--!strict
-- AUTO SELL's boxes, a grid of rarity by grade: BAG > GEAR > AUTO SELL (AutoSellGrid.GEAR; owner, 2026-12-11)
-- and PETS > MY PETS > AUTO SELL (AutoSellGrid.PETS; owner, 2026-12-31). A new piece or pet in a ticked box
-- is sold the moment it drops or hatches, for its gems. A rarity's name ticks or unticks its whole row, a
-- grade's letter its whole column. Mythic and rarer can't be ticked. Each change goes to the server at once
-- (`onChange` with every ticked box); the boxes follow the save when it comes back.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local GearUpgrade = require(ReplicatedStorage.Features.Gear.GearUpgrade)
local PetAutoSell = require(ReplicatedStorage.Features.Pets.PetAutoSell)
local PetConfig = require(ReplicatedStorage.Features.Pets.PetConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

local COLORS = SuperheroTheme.COLORS

-- The grid's columns (shares of the panel): the rarity names, then one per grade, then the price.
local NAME_X = 0.06
local NAME_WIDTH = 0.2
local FIRST_BOX_X = 0.29
local BOX_STEP = 0.095
local BOX_WIDTH = 0.075
local PRICE_X = 0.78
-- The grid's rows: the grade letters, then one per rarity, then Mythic's.
local HEADER_Y = 0.3
local FIRST_ROW_Y = 0.42
local ROW_STEP = 0.125
local ROW_HEIGHT = 0.1

type Box = {
	button: TextButton,
	stroke: UIStroke,
	check: ImageLabel,
}

-- What a grid sells: its boxes, their keys in the save, the gems by rarity, and its words.
export type Kind = {
	rarities: { string },
	grades: { string },
	key: (rarity: string, grade: string) -> string,
	gems: { [string]: number },
	about: string,
	rules: string,
	-- The line at the bottom: with no box ticked, and what the ticked boxes sell.
	none: string,
	sold: string,
}

export type AutoSellGrid = {
	kind: Kind,
	root: Frame,
	boxes: { [string]: Box },
	ticked: { [string]: boolean },
	summary: TextLabel,
	onChange: (keys: { string }) -> (),
}

local AutoSellGrid = {}

AutoSellGrid.GEAR = {
	rarities = GearConfig.AUTO_SELL_RARITIES,
	grades = GearConfig.AUTO_SELL_GRADES,
	key = GearUpgrade.autoSellKey,
	gems = GearConfig.SELL_GEMS,
	about = "TICK A BOX: NEW GEAR OF THAT RARITY AND GRADE IS SOLD THE MOMENT IT DROPS, FOR ITS GEMS.",
	rules = "MYTHIC GEAR CAN'T BE AUTO SOLD. TAP A RARITY OR GRADE TO TICK ITS WHOLE ROW.",
	none = "NOTHING IS AUTO SOLD: EVERY DROP GOES TO THE BAG",
	sold = "THOSE DROPS ARE SOLD AT ONCE",
} :: Kind

AutoSellGrid.PETS = {
	rarities = PetConfig.AUTO_SELL_RARITIES,
	grades = PetConfig.AUTO_SELL_GRADES,
	key = PetAutoSell.key,
	gems = PetConfig.SELL_GEMS,
	about = "TICK A BOX: NEW PETS OF THAT RARITY AND GRADE ARE SOLD THE MOMENT THEY HATCH, FOR THEIR GEMS.",
	rules = "MYTHIC AND RARER PETS ARE ALWAYS KEPT. TAP A RARITY OR GRADE TO TICK ITS WHOLE ROW.",
	none = "NOTHING IS AUTO SOLD: YOU KEEP EVERY PET YOU HATCH",
	sold = "THOSE PETS ARE SOLD AT ONCE",
} :: Kind

local function tickedKeys(grid: AutoSellGrid): { string }
	local keys = {}
	for _, rarity in grid.kind.rarities do
		for _, grade in grid.kind.grades do
			local key = grid.kind.key(rarity, grade)
			if grid.ticked[key] then
				table.insert(keys, key)
			end
		end
	end
	return keys
end

local function paint(grid: AutoSellGrid)
	local count = 0
	for key, box in grid.boxes do
		local on = grid.ticked[key] == true
		box.check.Visible = on
		box.button.BackgroundColor3 = if on then COLORS.CrimsonDeep else COLORS.Inset
		box.stroke.Color = if on then COLORS.CrimsonLight else COLORS.SteelDeep
		if on then
			count += 1
		end
	end
	grid.summary.Text = if count == 0
		then grid.kind.none
		elseif count == 1 then `1 BOX TICKED: {grid.kind.sold}`
		else `{count} BOXES TICKED: {grid.kind.sold}`
	grid.summary.TextColor3 = if count == 0 then COLORS.Muted else COLORS.CrimsonLight
end

-- Ticks every key in `keys` if any of them is unticked, otherwise unticks them all, and tells the
-- server.
local function toggle(grid: AutoSellGrid, keys: { string })
	local all = true
	for _, key in keys do
		all = all and grid.ticked[key] == true
	end
	for _, key in keys do
		grid.ticked[key] = if all then nil else true
	end
	SoundPlayer.play(if all then "ui_toggle_off" else "ui_toggle_on")
	paint(grid)
	grid.onChange(tickedKeys(grid))
end

local function label(name: string, text: string, color: Color3, position: UDim2, size: UDim2, parent: Instance)
	return SuperheroTheme.text(name, text, color, position, size, parent, { strokeThickness = 1.6, zIndex = 8 })
end

function AutoSellGrid.create(parent: Frame, kind: Kind, onChange: (keys: { string }) -> ()): AutoSellGrid
	local root = Instance.new("Frame")
	root.Name = "AutoSell"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 7
	root.Parent = parent

	local about =
		label("About", kind.about, COLORS.OffWhite, UDim2.fromScale(0.06, 0.035), UDim2.fromScale(0.88, 0.12), root)
	about.TextWrapped = true
	local rules =
		label("Rules", kind.rules, COLORS.Muted, UDim2.fromScale(0.06, 0.17), UDim2.fromScale(0.88, 0.1), root)
	rules.TextWrapped = true

	-- The header: each grade's letter, which ticks its whole column.
	local columns: { { TextButton } } = {}
	for index, grade in kind.grades do
		local header = Instance.new("TextButton")
		header.Name = `Grade{grade}`
		header.Text = ""
		header.AutoButtonColor = true
		header.BackgroundColor3 = MenuKit.GRADE_COLORS[grade]
		header.BorderSizePixel = 0
		header.Position = UDim2.fromScale(FIRST_BOX_X + (index - 1) * BOX_STEP, HEADER_Y)
		header.Size = UDim2.fromScale(BOX_WIDTH, ROW_HEIGHT * 0.9)
		header.ZIndex = 8
		header.Parent = root
		SuperheroTheme.corner(header, 3)
		SuperheroTheme.stroke(header, COLORS.Ink, 2)
		label("Letter", grade, COLORS.White, UDim2.fromScale(0.1, 0.1), UDim2.fromScale(0.8, 0.8), header).ZIndex = 9
		columns[index] = { header }
	end
	label(
		"PriceHeader",
		"SELLS FOR",
		COLORS.Muted,
		UDim2.fromScale(PRICE_X, HEADER_Y + 0.02),
		UDim2.fromScale(0.16, ROW_HEIGHT * 0.6),
		root
	)

	local grid: AutoSellGrid = {
		kind = kind,
		root = root,
		boxes = {},
		ticked = {},
		summary = label("Summary", "", COLORS.Muted, UDim2.fromScale(0.06, 0.92), UDim2.fromScale(0.88, 0.05), root),
		onChange = onChange,
	}

	for row, rarity in kind.rarities do
		local y = FIRST_ROW_Y + (row - 1) * ROW_STEP
		local color = COLORS.Rarity[rarity] or COLORS.Steel
		local rowKeys: { string } = {}
		local nameButton = Instance.new("TextButton")
		nameButton.Name = rarity
		nameButton.Text = ""
		nameButton.AutoButtonColor = true
		nameButton.BackgroundColor3 = COLORS.Inset
		nameButton.BorderSizePixel = 0
		nameButton.Position = UDim2.fromScale(NAME_X, y)
		nameButton.Size = UDim2.fromScale(NAME_WIDTH, ROW_HEIGHT)
		nameButton.ZIndex = 8
		nameButton.Parent = root
		SuperheroTheme.corner(nameButton, 3)
		SuperheroTheme.rarityStroke(SuperheroTheme.stroke(nameButton, color, 2), rarity)
		label("Name", string.upper(rarity), color, UDim2.fromScale(0.06, 0.18), UDim2.fromScale(0.88, 0.64), nameButton).ZIndex =
			9

		for index, grade in kind.grades do
			local key = kind.key(rarity, grade)
			table.insert(rowKeys, key)
			local button = Instance.new("TextButton")
			button.Name = key
			button.Text = ""
			button.AutoButtonColor = true
			button.BackgroundColor3 = COLORS.Inset
			button.BorderSizePixel = 0
			button.Position = UDim2.fromScale(FIRST_BOX_X + (index - 1) * BOX_STEP, y)
			button.Size = UDim2.fromScale(BOX_WIDTH, ROW_HEIGHT)
			button.ZIndex = 8
			button.Parent = root
			SuperheroTheme.corner(button, 3)
			local stroke = SuperheroTheme.stroke(button, COLORS.SteelDeep, 2)
			local check = SuperheroTheme.icon(
				"Check",
				UiIcons.Check,
				UDim2.fromScale(0.5, 0.5),
				UDim2.fromScale(0.7, 0.7),
				button,
				true
			)
			check.AnchorPoint = Vector2.new(0.5, 0.5)
			check.ImageColor3 = COLORS.White
			check.ZIndex = 9
			check.Visible = false
			grid.boxes[key] = { button = button, stroke = stroke, check = check }
			table.insert(columns[index], button)
			button.Activated:Connect(function()
				toggle(grid, { key })
			end)
		end
		nameButton.Activated:Connect(function()
			toggle(grid, rowKeys)
		end)

		label(
			"Price",
			`+{kind.gems[rarity] or 0} GEMS`,
			COLORS.CyanLight,
			UDim2.fromScale(PRICE_X, y + 0.015),
			UDim2.fromScale(0.16, ROW_HEIGHT * 0.7),
			root
		)
	end

	-- Mythic: always kept.
	local mythicY = FIRST_ROW_Y + #kind.rarities * ROW_STEP
	local mythicColor = COLORS.Rarity.Mythic
	local mythic = Instance.new("Frame")
	mythic.Name = "Mythic"
	mythic.BackgroundColor3 = COLORS.Inset
	mythic.BackgroundTransparency = 0.3
	mythic.BorderSizePixel = 0
	mythic.Position = UDim2.fromScale(NAME_X, mythicY)
	mythic.Size = UDim2.fromScale(NAME_WIDTH, ROW_HEIGHT)
	mythic.ZIndex = 8
	mythic.Parent = root
	SuperheroTheme.corner(mythic, 3)
	SuperheroTheme.stroke(mythic, mythicColor, 2)
	label("Name", "MYTHIC", mythicColor, UDim2.fromScale(0.06, 0.18), UDim2.fromScale(0.88, 0.64), mythic).ZIndex = 9
	label(
		"Kept",
		"ALWAYS KEPT",
		COLORS.Muted,
		UDim2.fromScale(FIRST_BOX_X, mythicY + 0.015),
		UDim2.fromScale(BOX_STEP * (#kind.grades - 1) + BOX_WIDTH, ROW_HEIGHT * 0.7),
		root
	)

	for index, cells in columns do
		local header = cells[1]
		local keys: { string } = {}
		for _, rarity in kind.rarities do
			table.insert(keys, kind.key(rarity, kind.grades[index]))
		end
		header.Activated:Connect(function()
			toggle(grid, keys)
		end)
	end

	paint(grid)
	return grid
end

-- The boxes the save has ticked.
function AutoSellGrid.setData(grid: AutoSellGrid, ticked: { string })
	table.clear(grid.ticked)
	for _, key in ticked do
		grid.ticked[key] = true
	end
	paint(grid)
end

return AutoSellGrid
