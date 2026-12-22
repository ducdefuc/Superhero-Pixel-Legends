--!strict
-- A piece of gear's stats as chips in a STATS card (the BAG, a hero's gear picker and the FORGE), two
-- across; with an odd number the main stat, always the first, has the top row to itself. One or two
-- stats take one row and six take three, and `show` makes the card taller to fit and says how tall
-- it is, so the screen can move what's below it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearConfig = require(ReplicatedStorage.Features.Gear.GearConfig)
local SuperheroTheme = require(script.Parent.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS

-- The gaps between the chips, as shares of their row's width and height.
local GAP_X = 0.025
local GAP_Y = 0.14
-- In a card with one row: where the chips start, and the room below them.
local TOP = 0.39
local BOTTOM = 0.10

type Chip = {
	root: Frame,
	label: TextLabel,
}

export type StatChips = {
	card: Frame,
	room: Frame,
	chips: { Chip },
	-- The card's height with one row, how many times that it is with 1, 2 and 3 rows, and its header
	-- texts with their places in it, which stay the same size.
	height: number,
	grow: { number },
	headers: { { label: TextLabel, y: number, height: number } },
}

local StatChips = {}

-- The chips in `card`, empty until `show`. `card` has its size for one row, `grow` says how many
-- times as tall it gets for 1, 2 and 3, and `headers` are the texts above the chips.
function StatChips.create(card: Frame, zIndex: number, grow: { number }, headers: { TextLabel }): StatChips
	local room = Instance.new("Frame")
	room.Name = "Chips"
	room.BackgroundTransparency = 1
	room.ZIndex = zIndex
	room.Parent = card
	local most = 1
	for _, count in GearConfig.STAT_COUNT do
		most = math.max(most, count)
	end
	local chips: { Chip } = {}
	for index = 1, most do
		local root = Instance.new("Frame")
		root.Name = `Stat{index}`
		root.BackgroundColor3 = COLORS.Track
		root.BorderSizePixel = 0
		root.Visible = false
		root.ZIndex = zIndex
		root.Parent = room
		SuperheroTheme.corner(root, 3)
		SuperheroTheme.stroke(root, if index == 1 then COLORS.EmeraldDeep else COLORS.CyanDeep, 1.3)
		local label = SuperheroTheme.text(
			"Text",
			"",
			if index == 1 then COLORS.EmeraldLight else COLORS.CyanLight,
			UDim2.fromScale(0.04, 0.1),
			UDim2.fromScale(0.92, 0.8),
			root,
			{ strokeThickness = 1.3, zIndex = zIndex + 1 }
		)
		label.RichText = true
		table.insert(chips, { root = root, label = label })
	end
	local places = {}
	for _, label in headers do
		table.insert(places, { label = label, y = label.Position.Y.Scale, height = label.Size.Y.Scale })
	end
	return { card = card, room = room, chips = chips, height = card.Size.Y.Scale, grow = grow, headers = places }
end

-- Shows `lines`, one chip each, and returns the card's height for them.
function StatChips.show(stats: StatChips, lines: { string }): number
	local count = math.min(#lines, #stats.chips)
	-- The odd one out is the main stat, on a row of its own (a second chip shares the only row).
	local alone = count % 2
	local rows = math.max(math.ceil(count / 2), 1)
	local grow = stats.grow[rows] or stats.grow[#stats.grow]
	local height = stats.height * grow
	stats.card.Size = UDim2.new(stats.card.Size.X, UDim.new(height, 0))
	for _, header in stats.headers do
		local label = header.label
		label.Position = UDim2.new(label.Position.X, UDim.new(header.y / grow, 0))
		label.Size = UDim2.new(label.Size.X, UDim.new(header.height / grow, 0))
	end
	stats.room.Position = UDim2.fromScale(0.035, TOP / grow)
	stats.room.Size = UDim2.fromScale(0.935, 1 - (TOP + BOTTOM) / grow)
	-- One row's share of the room, with a gap of GAP_Y rows between two.
	local row = 1 / (rows + GAP_Y * (rows - 1))
	for index, chip in stats.chips do
		chip.root.Visible = index <= count
		if index <= count then
			local place = index + alone - 1
			local wide = alone == 1 and index == 1
			local column = if wide then 0 else place % 2
			local width = if wide then 1 else (1 - GAP_X) / 2
			local down = if wide then 0 else place // 2
			chip.root.Position = UDim2.fromScale(column * (width + GAP_X), down * row * (1 + GAP_Y))
			chip.root.Size = UDim2.fromScale(width, row)
			chip.label.Text = lines[index]
		end
	end
	return height
end

return StatChips
