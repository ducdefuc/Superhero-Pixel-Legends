--!strict
-- "A GIFT FROM THE GAME'S TEAM": the window a player gets when an admin gave them something (docs/ADMIN_PANEL.md), at once
-- or on their next visit. It's theirs already, so the window only tells them. It never says who gave it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GrantCatalog = require(ReplicatedStorage.Features.Admin.GrantCatalog)
local SummonConfig = require(ReplicatedStorage.Features.Summon.SummonConfig)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local ClearScreen = require(script.Parent.Parent.UI.ClearScreen)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GrantArt = require(script.Parent.GrantArt)

type Gift = { id: string, kind: string, item: string, count: number, grade: string? }

local COLORS = SuperheroTheme.COLORS
local at = UDim2.fromScale

-- Seconds the screen has to be clear first (longer than the other windows that open by themselves, so only one of them
-- opens at a time), and its place over the menus.
local CLEAR_FOR, WINDOW_Z = 2, 80
-- The most gifts one window shows, and how many of them side by side.
local MOST, COLUMNS = 6, 3

local GiftWindow = {}

-- Whether it lies sealed in the BAG until the player opens it there.
local function isSealed(entry: GrantCatalog.Entry): boolean
	return entry.kind == "Pass"
		or entry.skin ~= nil
		or entry.hero ~= nil
		or (entry.kind == "Hero" and SummonConfig.isHeroItem(entry.rarity or ""))
end

-- Opens it in `layer` and yields until it's closed.
local function show(layer: Frame, gifts: { Gift })
	local modal = SuperheroTheme.modal({
		name = "GiftWindow",
		title = "A GIFT FROM THE GAME'S TEAM",
		parent = layer,
		size = at(0.62, 0.7),
	})
	modal.shade.ZIndex = WINDOW_Z
	-- (The title is longer than a menu's.)
	local plaque = modal.titleLabel.Parent :: GuiObject
	plaque.Size = at(0.8, 0.115)
	local content = modal.content

	local rays = SuperheroTheme.icon("Rays", UiIcons.Pets.Sunburst, at(0.5, 0.38), at(1.05, 1.05), content, false)
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.SizeConstraint = Enum.SizeConstraint.RelativeYY
	rays.ImageColor3 = COLORS.Gold
	rays.ImageTransparency = 0.6
	rays.ZIndex = 6

	local function text(words: string, x: number, y: number, w: number, h: number, color: Color3)
		SuperheroTheme.text("Text", words, color, at(x, y), at(w, h), content, { strokeThickness = 2, zIndex = 9 }).TextWrapped =
			true
	end
	local sealed = false
	local rows = math.ceil(#gifts / COLUMNS)
	for index, gift in gifts do
		local entry = GrantCatalog.find(gift.kind, gift.item)
		local words = GrantCatalog.words(gift.kind, gift.item, gift.count, gift.grade)
		local color = if entry then GrantArt.color(entry) else COLORS.White
		sealed = sealed or (entry ~= nil and isSealed(entry))
		if #gifts == 1 then
			if entry then
				GrantArt.show(content, entry, at(0.3, 0.07), at(0.4, 0.44), 8)
			end
			text(words, 0.03, 0.535, 0.94, 0.12, color)
			if entry and entry.about ~= "" then
				text(entry.about, 0.03, 0.65, 0.94, 0.105, COLORS.OffWhite)
			end
		else
			local row = (index - 1) // COLUMNS
			local inRow = if row == rows - 1 then #gifts - row * COLUMNS else COLUMNS
			local width, height = 1 / COLUMNS, 0.7 / rows
			local x = (1 - inRow * width) / 2 + ((index - 1) % COLUMNS) * width
			local y = 0.05 + row * height
			if entry then
				GrantArt.show(content, entry, at(x + width * 0.15, y), at(width * 0.7, height * 0.66), 8)
			end
			text(words, x + width * 0.04, y + height * 0.67, width * 0.92, height * 0.3, color)
		end
	end
	if sealed then
		text("WHAT'S SEALED WAITS IN YOUR BAG", 0.1, 0.765, 0.8, 0.055, COLORS.EmeraldLight)
	end

	local turn = TweenService:Create(
		rays,
		TweenInfo.new(24, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
		{ Rotation = 360 }
	)
	turn:Play()
	local open = true
	local function close()
		if open then
			open = false
			turn:Cancel()
			modal.shade:Destroy()
			SoundPlayer.play("ui_modal_close")
		end
	end
	local thanks = MoreKit.button("Thanks", "THANKS!", at(0.3, 0.84), at(0.4, 0.15), content, "Green", 9)
	thanks.root.Activated:Connect(close)
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Visible = true
	modal.panelScale.Scale = 0.88
	TweenService:Create(modal.panelScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
	SoundPlayer.play("battle_drop_special")
	while open and modal.shade.Parent do
		task.wait(0.1)
	end
end

-- Shows this player's gifts in the last of `layers`, once all of them are clear.
function GiftWindow.start(layers: { Frame })
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AdminGive") :: RemoteEvent
	local queue: { Gift } = {}
	-- The server sends everything unseen each time, so what's shown or in the queue comes again.
	local known: { [string]: boolean } = {}
	local running = false
	local function run()
		while #queue > 0 do
			ClearScreen.wait(layers, CLEAR_FOR)
			local shown: { Gift }, ids: { string } = {}, {}
			while #queue > 0 and #shown < MOST do
				local gift = table.remove(queue, 1) :: Gift
				table.insert(shown, gift)
				table.insert(ids, gift.id)
			end
			show(layers[#layers], shown)
			remote:FireServer("Seen", ids)
		end
		running = false
	end
	remote.OnClientEvent:Connect(function(kind: string, gifts: any)
		if kind ~= "Gifts" then
			return
		end
		for _, gift in gifts :: { Gift } do
			if not known[gift.id] then
				known[gift.id] = true
				table.insert(queue, gift)
			end
		end
		if not running and #queue > 0 then
			running = true
			task.spawn(run)
		end
	end)
	remote:FireServer("Hello")
end

return GiftWindow
