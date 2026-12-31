--!strict
-- GIVE in the admin panel (docs/ADMIN_PANEL.md), one step at a time: who gets it (someone in this server, or anyone by
-- username), then what (the catalog's tabs, with a search), then how many and a question (GiveDialog). The server checks
-- all of it again (Server/Admin/GrantDesk); this page only asks it, on the AdminGive remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GrantCatalog = require(ReplicatedStorage.Features.Admin.GrantCatalog)
local AuctionKit = require(script.Parent.Parent.More.AuctionKit)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local GiveDialog = require(script.Parent.GiveDialog)
local GrantArt = require(script.Parent.GrantArt)

type Entry = GrantCatalog.Entry
type Person = { userId: number, name: string, displayName: string, level: number, place: string }

export type GivePage = {
	-- The page came up: the list of players here is made again.
	shown: () -> (),
	-- The panel closes.
	hidden: () -> (),
}

local COLORS = SuperheroTheme.COLORS
local at = UDim2.fromScale

local TABS: { { kind: GrantCatalog.Kind, text: string } } = {
	{ kind = "Currency", text = "CURRENCY" },
	{ kind = "Item", text = "ITEMS" },
	{ kind = "Material", text = "MATERIALS" },
	{ kind = "Gear", text = "GEAR" },
	{ kind = "Hero", text = "HEROES" },
	{ kind = "Pet", text = "PETS" },
	{ kind = "Product", text = "PRODUCTS" },
	{ kind = "Pass", text = "GAMEPASSES" },
}
local PLACES = {
	Here = "IN THIS SERVER",
	Elsewhere = "IN ANOTHER SERVER",
	Away = "NOT PLAYING NOW",
}
-- Tiles made in one frame, so a long list doesn't stop the game.
local TILES_A_FRAME = 24
-- Seconds without an answer before FIND can be pressed again.
local FIND_TIMEOUT = 30

local GivePage = {}

-- A scrolling grid with `columns` cells across, each `ratio` times as wide as it's tall.
local function grid(parent: Instance, position: UDim2, size: UDim2, columns: number, ratio: number): ScrollingFrame
	local frame = Instance.new("ScrollingFrame")
	frame.Name = "Grid"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Position = position
	frame.Size = size
	frame.ScrollingDirection = Enum.ScrollingDirection.Y
	frame.ScrollBarThickness = 6
	frame.ScrollBarImageColor3 = COLORS.Gold
	frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	frame.CanvasSize = UDim2.new()
	frame.ZIndex = 6
	frame.Parent = parent
	local layout = Instance.new("UIGridLayout")
	layout.CellPadding = UDim2.fromOffset(6, 6)
	layout.CellSize = UDim2.new(1 / columns, -8, 0, 0)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame
	local shape = Instance.new("UIAspectRatioConstraint")
	shape.AspectRatio = ratio
	shape.AspectType = Enum.AspectType.ScaleWithParentSize
	shape.DominantAxis = Enum.DominantAxis.Width
	shape.Parent = layout
	return frame
end

local function clear(frame: ScrollingFrame)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	frame.CanvasPosition = Vector2.zero
end

local function headshot(parent: Instance, userId: number, position: UDim2, size: UDim2)
	local image = SuperheroTheme.icon(
		"Headshot",
		`rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`,
		position,
		size,
		parent,
		true
	)
	image.ResampleMode = Enum.ResamplerMode.Default
	image.BackgroundTransparency = 0
	image.BackgroundColor3 = COLORS.Inset
	image.ZIndex = 9
	return image
end

local function label(
	parent: Instance,
	words: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	left: boolean?
): TextLabel
	return SuperheroTheme.text("Label", words, color, at(x, y), at(w, h), parent, {
		align = if left then Enum.TextXAlignment.Left else nil,
		strokeThickness = 1.6,
		zIndex = 9,
	})
end

function GivePage.create(page: Frame): GivePage
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AdminGive") :: RemoteEvent
	local person: Person? = nil
	local finding = 0

	-- Who.
	local who = MoreKit.frame("Who", at(0, 0), at(1, 1), page, 5)
	label(who, "WHO GETS IT?", 0, 0, 1, 0.09, COLORS.GoldLight)
	local nameBox = AuctionKit.field(who, "TYPE A USERNAME", "", 0.12, 0.12, 0.54, 0.14, false)
	local findButton = MoreKit.button("Find", "FIND", at(0.68, 0.12), at(0.2, 0.14), who, "Blue")
	local message = label(who, "", 0, 0.28, 1, 0.065, COLORS.CrimsonLight)
	label(who, "OR PICK SOMEONE IN THIS SERVER", 0, 0.365, 1, 0.06, COLORS.OffWhite)
	local people = grid(who, at(0, 0.45), at(1, 0.55), 3, 4.6)

	-- What.
	local what = MoreKit.frame("What", at(0, 0), at(1, 1), page, 5)
	what.Visible = false
	local strip = MoreKit.frame("Person", at(0, 0), at(0.45, 0.13), what, 6)
	local change = MoreKit.button("Change", "CHANGE PLAYER", at(0.8, 0), at(0.2, 0.13), what, "Blue")
	local search = AuctionKit.field(what, "SEARCH", "", 0.47, 0, 0.31, 0.13, false)
	local side = MoreKit.frame("Kinds", at(0, 0.165), at(0.17, 0.835), what, 6)
	local tiles = grid(what, at(0.185, 0.165), at(0.815, 0.835), 5, 1.02)
	local nothing = label(what, "NOTHING BY THAT NAME", 0.185, 0.45, 0.815, 0.08, COLORS.Muted)
	nothing.Visible = false

	local dialog = GiveDialog.create(page, function(grant)
		local to = person
		if to then
			remote:FireServer("Give", to.userId, grant)
		end
	end)

	local kind: GrantCatalog.Kind = "Currency"
	-- Counts fillings, so an old one stops when the next begins.
	local filling = 0
	local function tile(entry: Entry, order: number)
		local button = MenuKit.blankButton(entry.id, COLORS.Inset, at(0, 0), at(1, 1), tiles)
		button.LayoutOrder = order
		button.ZIndex = 7
		local trim = SuperheroTheme.cardBevel(button, UiIcons.Slices.Raid.Steel, 9, 0.28)
		local look = GrantArt.look(entry)
		if look then
			SuperheroTheme.rarityTrim(trim, look)
		end
		GrantArt.show(button, entry, at(0.14, 0.07), at(0.72, 0.56), 8)
		-- (One word gets one row's height, so it isn't larger than the names on two.)
		local rows = if string.find(entry.name, " ", 1, true) then 2 else 1
		label(button, entry.name, 0.07, 0.785 - rows * 0.0675, 0.86, rows * 0.135, COLORS.White).TextWrapped = rows > 1
		button.Activated:Connect(function()
			local to = person
			if to then
				SoundPlayer.play("ui_click")
				dialog.open(entry, to.name)
			end
		end)
	end
	local function fill()
		filling += 1
		local mine = filling
		clear(tiles)
		local wanted = string.upper(search.Text)
		local found: { Entry } = {}
		for _, entry in GrantCatalog.list(kind) do
			if wanted == "" or string.find(entry.name, wanted, 1, true) then
				table.insert(found, entry)
			end
		end
		nothing.Visible = #found == 0
		task.spawn(function()
			for index, entry in found do
				if filling ~= mine then
					return
				end
				tile(entry, index)
				if index % TILES_A_FRAME == 0 then
					task.wait()
				end
			end
		end)
	end
	local kindButtons: { SuperheroTheme.ArcadeButton } = {}
	for index, tab in TABS do
		local made =
			MoreKit.button(tab.kind, tab.text, at(0, (index - 1) / #TABS), at(1, 1 / #TABS - 0.012), side, "Cobalt")
		table.insert(kindButtons, made)
		made.root.Activated:Connect(function()
			SoundPlayer.play("ui_tab")
			kind = tab.kind
			for other, one in kindButtons do
				one.setPalette(MoreKit.PALETTES[if other == index then "Gold" else "Cobalt"])
			end
			-- (Setting the text fills the grid itself.)
			if search.Text ~= "" then
				search.Text = ""
			else
				fill()
			end
		end)
	end
	kindButtons[1].setPalette(MoreKit.PALETTES.Gold)
	search:GetPropertyChangedSignal("Text"):Connect(fill)

	local function pick(found: Person?)
		person = found
		who.Visible = found == nil
		what.Visible = found ~= nil
		if found == nil then
			return
		end
		for _, child in strip:GetChildren() do
			child:Destroy()
		end
		headshot(strip, found.userId, at(0, 0), at(0.2, 1))
		label(strip, string.upper(found.name), 0.2, 0.04, 0.78, 0.5, COLORS.White, true)
		label(
			strip,
			`LEVEL {found.level}  {PLACES[found.place] or ""}`,
			0.2,
			0.6,
			0.78,
			0.36,
			if found.place == "Away" then COLORS.Muted else COLORS.EmeraldLight,
			true
		)
		fill()
	end

	local function find(wanted: string | number)
		if finding ~= 0 then
			return
		end
		local mine = os.clock()
		finding = mine
		message.TextColor3 = COLORS.GoldLight
		message.Text = "LOOKING..."
		SoundPlayer.play("ui_click")
		remote:FireServer("Find", wanted)
		task.delay(FIND_TIMEOUT, function()
			if finding == mine then
				finding = 0
				message.TextColor3 = COLORS.CrimsonLight
				message.Text = "NO ANSWER. TRY AGAIN"
			end
		end)
	end
	local function findTyped()
		if nameBox.Text ~= "" then
			find(nameBox.Text)
		end
	end
	findButton.root.Activated:Connect(findTyped)
	nameBox.FocusLost:Connect(function(enter)
		if enter then
			findTyped()
		end
	end)
	change.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		dialog.close()
		pick(nil)
	end)

	local function listPeople()
		clear(people)
		local here = Players:GetPlayers()
		table.sort(here, function(a, b)
			return string.lower(a.Name) < string.lower(b.Name)
		end)
		for index, player in here do
			local row = MenuKit.blankButton(player.Name, COLORS.Inset, at(0, 0), at(1, 1), people)
			row.LayoutOrder = index
			row.ZIndex = 7
			SuperheroTheme.corner(row, 3)
			SuperheroTheme.stroke(row, COLORS.Steel, 1.6)
			headshot(row, player.UserId, at(0.02, 0.1), at(0.2, 0.8))
			label(row, string.upper(player.Name), 0.22, 0.24, 0.75, 0.52, COLORS.White, true)
			row.Activated:Connect(function()
				find(player.UserId)
			end)
		end
	end
	local function listAgain()
		if who.Visible and page.Visible then
			task.defer(listPeople)
		end
	end
	Players.PlayerAdded:Connect(listAgain)
	Players.PlayerRemoving:Connect(listAgain)

	remote.OnClientEvent:Connect(function(action: string, value: any, line: any)
		if action == "Found" then
			if finding == 0 then
				return
			end
			finding = 0
			if value then
				message.Text = ""
				nameBox.Text = ""
				pick(value)
			else
				message.TextColor3 = COLORS.CrimsonLight
				message.Text = tostring(line)
				SoundPlayer.play("ui_error")
			end
		elseif action == "Gave" then
			dialog.answered(value == true, tostring(line))
		end
	end)

	return {
		shown = function()
			if person == nil then
				listPeople()
			end
		end,
		hidden = dialog.close,
	}
end

return GivePage
