--!strict
-- A small window about one of the BAG's items, over everything else: CHECK YOUR BAG! after a purchase that landed there
-- (owner, 2026-12-31), and what a gamepass just turned on. They wait for each other, and for whatever fills their layer
-- (a bought hero's reveal).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local BagItems = require(ReplicatedStorage.Features.Bag.BagItems)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local BagArt = require(script.Parent.BagArt)
local ClearScreen = require(script.Parent.Parent.UI.ClearScreen)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS
local at = UDim2.fromScale

-- Seconds its layer has to be clear before it opens, and its place over the layer's other things.
local CLEAR_FOR, WINDOW_Z = 0.3, 80
-- A line on its own that's longer than this many letters takes two rows.
local ONE_ROW = 50

export type Button = { text: string, color: MoreKit.ButtonColor, run: (() -> ())? }
export type Options = {
	title: string,
	item: BagItems.BagItem,
	-- Under the item's name, the first one larger.
	lines: { string },
	-- One or two, left to right. Each closes the window; the X does too.
	buttons: { Button },
}

local ItemWindow = {}

-- The BAG's item for a sealed gamepass, skin or hero, by its id.
function ItemWindow.item(kind: "Pass" | "Skin" | "Hero", id: string): BagItems.BagItem?
	for _, item in BagItems do
		if item.id == `{kind}:{id}` then
			return item
		end
	end
	return nil
end

local function colorOf(item: BagItems.BagItem): Color3
	local skin = if item.skinId then SkinDefinitions[item.skinId] else nil
	return if skin then skin.color else COLORS.Rarity[item.rarity] or COLORS.GoldLight
end

-- Opens it and yields until it's closed.
local function show(layer: Frame, options: Options)
	local item = options.item
	local modal = SuperheroTheme.modal({
		name = "ItemWindow",
		title = options.title,
		parent = layer,
		size = at(0.5, 0.66),
	})
	modal.shade.ZIndex = WINDOW_Z
	local content = modal.content
	local color = colorOf(item)

	local rays = SuperheroTheme.icon("Rays", UiIcons.Pets.Sunburst, at(0.5, 0.29), at(0.95, 0.95), content, false)
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.SizeConstraint = Enum.SizeConstraint.RelativeYY
	rays.ImageColor3 = color
	rays.ImageTransparency = 0.55
	rays.ZIndex = 6
	local picture = BagArt.buildPicture(content, at(0.5, 0.29), at(0.5, 0.5), 7)
	BagArt.showEntry(picture, {
		key = `item:{item.id}`,
		name = item.name,
		rarity = item.rarity,
		tab = item.tab,
		item = item,
		piece = nil,
		count = 1,
	})

	local function text(name: string, words: string, tint: Color3, y: number, h: number, stroke: number)
		SuperheroTheme.text(name, words, tint, at(0.03, y), at(0.94, h), content, {
			strokeThickness = stroke,
			zIndex = 9,
		})
	end
	text("Name", string.upper(item.name), color, 0.565, 0.11, 2.4)
	for index, line in options.lines do
		local first = index == 1
		local tall = #options.lines == 1 and #line > ONE_ROW
		text(
			`Line{index}`,
			line,
			if first then COLORS.OffWhite else COLORS.EmeraldLight,
			0.685 + (index - 1) * 0.075,
			if tall then 0.13 elseif first then 0.07 else 0.06,
			1.5
		)
	end

	local turn = TweenService:Create(
		rays,
		TweenInfo.new(24, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
		{ Rotation = 360 }
	)
	turn:Play()
	local open = true
	local function close(run: (() -> ())?)
		if not open then
			return
		end
		open = false
		turn:Cancel()
		modal.shade:Destroy()
		if run then
			SoundPlayer.play("ui_click")
			run()
		else
			SoundPlayer.play("ui_modal_close")
		end
	end
	local count = #options.buttons
	local width = if count > 1 then 0.45 else 0.5
	for index, button in options.buttons do
		local x = if count > 1 then 0.03 + (index - 1) * 0.49 else 0.25
		local made =
			MoreKit.button(`Button{index}`, button.text, at(x, 0.85), at(width, 0.15), content, button.color, 9)
		made.root.Activated:Connect(function()
			close(button.run)
		end)
	end
	modal.closeButton.root.Activated:Connect(function()
		close()
	end)
	modal.shade.Visible = true
	modal.panelScale.Scale = 0.88
	TweenService:Create(modal.panelScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
	while open and modal.shade.Parent do
		task.wait(0.1)
	end
end

local queues: { [Frame]: { Options } } = {}

-- Opens it in `layer` once that's clear, after the ones asked for before it.
function ItemWindow.show(layer: Frame, options: Options)
	local waiting = queues[layer]
	if waiting then
		table.insert(waiting, options)
		return
	end
	local queue = { options }
	queues[layer] = queue
	task.spawn(function()
		while #queue > 0 do
			ClearScreen.wait({ layer }, CLEAR_FOR)
			show(layer, table.remove(queue, 1) :: Options)
		end
		queues[layer] = nil
	end)
end

return ItemWindow
