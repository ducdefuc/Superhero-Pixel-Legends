--!strict
-- Who gets the gift: the players in this server, over the window that sells it (the SHOP's, the New Year event's). The
-- caller sends the pick to the shop's server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS
local RAID_SLICES = UiIcons.Slices.Raid
local at = UDim2.fromScale

export type GiftPicker = {
	-- `id` is the gift's (a pass's or an offer's), `name` what it's called.
	open: (id: string, name: string) -> (),
	close: () -> (),
}

local GiftPicker = {}

function GiftPicker.create(parent: Instance, onPick: (id: string, userId: number) -> ()): GiftPicker
	local layer = Instance.new("TextButton")
	layer.Name = "GiftPicker"
	layer.Text = ""
	layer.AutoButtonColor = false
	layer.BackgroundColor3 = COLORS.Ink
	layer.BackgroundTransparency = 0.3
	layer.BorderSizePixel = 0
	layer.Size = at(1, 1)
	layer.Visible = false
	layer.ZIndex = 20
	layer.Parent = parent
	local plate = MoreKit.card("Plate", at(0.22, 0.06), at(0.56, 0.88), layer, 21)
	-- A popup's panel, in gold like the loyalty reward's.
	SuperheroTheme.cardBevel(plate, RAID_SLICES.Gold, 22, 0.6)
	plate.Active = true
	local title = SuperheroTheme.text("Title", "GIFT TO:", COLORS.GoldLight, at(0.05, 0.03), at(0.9, 0.1), plate, {
		strokeThickness = 2,
		zIndex = 23,
	})
	local hint = "PICK A PLAYER IN THIS SERVER. IT LANDS IN THEIR BAG."
	SuperheroTheme.text("Hint", hint, COLORS.Muted, at(0.05, 0.13), at(0.9, 0.06), plate, {
		strokeThickness = 1.2,
		zIndex = 23,
	})
	local list = Instance.new("ScrollingFrame")
	list.Name = "Players"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = at(0.05, 0.21)
	list.Size = at(0.9, 0.6)
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = COLORS.Gold
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ZIndex = 22
	list.Parent = plate
	local listLayout = Instance.new("UIListLayout")
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Padding = UDim.new(0, 6)
	listLayout.Parent = list
	local nobody = "NOBODY ELSE IS IN THIS SERVER RIGHT NOW"
	local empty = SuperheroTheme.text("Empty", nobody, COLORS.Muted, at(0.08, 0.4), at(0.84, 0.14), plate, {
		strokeThickness = 1.4,
		zIndex = 23,
	})
	empty.TextWrapped = true

	local function close()
		layer.Visible = false
	end
	local cancel = MoreKit.button("Cancel", "CANCEL", at(0.3, 0.84), at(0.4, 0.12), plate, "Red", 23)
	cancel.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		close()
	end)
	layer.Activated:Connect(close)

	local function addRow(id: string, player: Player, order: number)
		local row = Instance.new("TextButton")
		row.Name = `Player{player.UserId}`
		row.Text = ""
		row.AutoButtonColor = false
		row.BackgroundColor3 = COLORS.White
		row.BorderSizePixel = 0
		row.LayoutOrder = order
		row.Size = UDim2.new(1, -8, 0, 40)
		row.ZIndex = 23
		row.Parent = list
		SuperheroTheme.corner(row, 3)
		SuperheroTheme.gradient(row, COLORS.PlateTop, COLORS.PlateBottom, 90)
		local stroke = SuperheroTheme.stroke(row, COLORS.Steel, 2)
		local trim = SuperheroTheme.cardBevel(row, RAID_SLICES.Steel, 24, 0.28)
		local name = string.upper(player.DisplayName)
		SuperheroTheme.text("Name", name, COLORS.White, at(0.04, 0.12), at(0.6, 0.76), row, {
			align = Enum.TextXAlignment.Left,
			strokeThickness = 1.6,
			zIndex = 24,
		})
		local user = `@{string.upper(player.Name)}`
		SuperheroTheme.text("User", user, COLORS.Muted, at(0.6, 0.25), at(0.37, 0.5), row, {
			align = Enum.TextXAlignment.Right,
			strokeThickness = 1.2,
			zIndex = 24,
		})
		row.MouseEnter:Connect(function()
			stroke.Color = COLORS.GoldLight
			SuperheroTheme.setTrim(trim, true)
		end)
		row.MouseLeave:Connect(function()
			stroke.Color = COLORS.Steel
			SuperheroTheme.setTrim(trim, false)
		end)
		row.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			close()
			onPick(id, player.UserId)
		end)
	end

	return {
		open = function(id: string, name: string)
			title.Text = `GIFT {name} TO:`
			for _, child in list:GetChildren() do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			local others = {}
			for _, player in Players:GetPlayers() do
				if player ~= Players.LocalPlayer then
					table.insert(others, player)
				end
			end
			table.sort(others, function(a, b)
				return a.DisplayName:lower() < b.DisplayName:lower()
			end)
			empty.Visible = #others == 0
			for order, player in others do
				addRow(id, player, order)
			end
			layer.Visible = true
		end,
		close = close,
	}
end

return GiftPicker
