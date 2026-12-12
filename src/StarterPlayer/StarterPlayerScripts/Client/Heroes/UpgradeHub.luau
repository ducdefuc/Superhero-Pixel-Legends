--!strict
-- Heroes > UPGRADE: a pop-up over the Heroes window (which stays open behind it, owner 2026-12-11)
-- with a card for each upgrade system, as in the owner's recording (2026-12-10): ASCENSIONS (coming
-- soon) and EMBLEMS, with the token count and a red dot while a team hero has no emblem and there's
-- a token to roll it with, and GEAR (power up, reforge, craft and auto sell, owner 2026-12-11), with
-- the ore count and a red dot while a reforge waits for its choice. X, or a tap outside it, closes it
-- and leaves the Heroes window as it was. HeroesMenu opens and closes it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView

local COLORS = SuperheroTheme.COLORS

-- The window's size, and the size of the Heroes window, whose title plaque and X this one's match
-- (theirs are sized by the window).
local SIZE = Vector2.new(0.78, 0.5)
-- Over the Heroes window, under its pop-ups (the hero details sit at 20).
local POPUP_Z = 15
-- Each card's width, and the gap around them.
local CARD_WIDTH = 0.29
local CARD_GAP = (1 - 3 * CARD_WIDTH) / 4
local HEROES_SIZE = Vector2.new(0.9, 0.84)

export type UpgradeHub = {
	modal: SuperheroTheme.Modal,
	emblemsCard: TextButton,
	ascensionsCard: TextButton,
	gearCard: TextButton,
	tokensLabel: TextLabel,
	oreLabel: TextLabel,
	emblemsDot: ImageLabel,
	gearDot: ImageLabel,
	soonVersion: number,
}

local UpgradeHub = {}

-- The card in place `index` (1 to 3, left to right).
local function card(name: string, index: number, rim: Color3, top: Color3, bottom: Color3, parent: Frame): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.White
	button.BorderSizePixel = 0
	button.Position = UDim2.fromScale(CARD_GAP + (index - 1) * (CARD_WIDTH + CARD_GAP), 0.1)
	button.Size = UDim2.fromScale(CARD_WIDTH, 0.8)
	button.ZIndex = 6
	button.Parent = parent
	SuperheroTheme.gradient(button, top, bottom)
	SuperheroTheme.corner(button, 3)
	SuperheroTheme.stroke(button, rim, 3)
	return button
end

local function cardText(
	name: string,
	text: string,
	color: Color3,
	y: number,
	height: number,
	parent: Instance
): TextLabel
	return SuperheroTheme.text(
		name,
		text,
		color,
		UDim2.fromScale(0.06, y),
		UDim2.fromScale(0.88, height),
		parent,
		{ strokeThickness = 1.8, zIndex = 8 }
	)
end

-- A card's icon: a flat pixel icon from tools/ui/make_icons.py, tinted `tint` (white keeps its own
-- colors), the same size and place on every card.
local function cardIcon(image: string, tint: Color3, parent: TextButton)
	local icon =
		SuperheroTheme.icon("Icon", image, UDim2.fromScale(0.5, 0.08), UDim2.fromScale(0.5, 0.42), parent, true)
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.ImageColor3 = tint
	icon.ZIndex = 7
end

-- The red dot in a card's corner, shown while there's something to do there.
local function notifyDot(parent: TextButton): ImageLabel
	local dot = Instance.new("ImageLabel")
	dot.Name = "Notify"
	dot.BackgroundTransparency = 1
	dot.Image = UiIcons.NotifyBadge
	dot.ResampleMode = Enum.ResamplerMode.Pixelated
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.03, 0.03)
	dot.Size = UDim2.fromScale(0.16, 0.16)
	dot.SizeConstraint = Enum.SizeConstraint.RelativeXX
	dot.Visible = false
	dot.ZIndex = 9
	dot.Parent = parent
	return dot
end

function UpgradeHub.create(parent: Frame): UpgradeHub
	local modal = SuperheroTheme.modal({
		name = "Upgrade",
		title = "UPGRADE",
		parent = parent,
		size = UDim2.fromScale(SIZE.X, SIZE.Y),
	})
	modal.shade.ZIndex = POPUP_Z
	local content = modal.content
	local grow = HEROES_SIZE / SIZE
	local chrome: { GuiObject } = { modal.titleLabel.Parent :: GuiObject, modal.closeButton.root }
	for _, piece in chrome do
		piece.Size = UDim2.fromScale(piece.Size.X.Scale * grow.X, piece.Size.Y.Scale * grow.Y)
	end

	-- ASCENSIONS: not built yet.
	local ascensionsCard =
		card("Ascensions", 1, COLORS.SteelDeep, Color3.fromRGB(58, 44, 50), Color3.fromRGB(34, 26, 32), content)
	-- A yellow star.
	cardIcon(UiIcons.Spark, COLORS.GoldLight, ascensionsCard)
	cardText("Title", "ASCENSIONS", COLORS.White, 0.56, 0.14, ascensionsCard)
	cardText("Info", "COMING SOON", COLORS.Muted, 0.74, 0.09, ascensionsCard)

	-- EMBLEMS
	local emblemsCard =
		card("Emblems", 2, COLORS.PurpleLight, Color3.fromRGB(72, 50, 150), Color3.fromRGB(40, 26, 92), content)
	-- A crimson crest with a gold star, in its own colors.
	cardIcon(UiIcons.Emblem, COLORS.White, emblemsCard)
	cardText("Title", "EMBLEMS", COLORS.White, 0.56, 0.14, emblemsCard)
	local tokensLabel = cardText("Info", "TOKENS 0", COLORS.OffWhite, 0.74, 0.09, emblemsCard)

	-- GEAR: an anvil and hammer, in its own colors.
	local gearCard = card("Gear", 3, COLORS.Amber, Color3.fromRGB(150, 76, 26), Color3.fromRGB(84, 38, 16), content)
	cardIcon(UiIcons.Forge, COLORS.White, gearCard)
	cardText("Title", "GEAR", COLORS.White, 0.56, 0.14, gearCard)
	local oreLabel = cardText("Info", "ORE 0", COLORS.OffWhite, 0.74, 0.09, gearCard)

	local hub: UpgradeHub = {
		modal = modal,
		emblemsCard = emblemsCard,
		ascensionsCard = ascensionsCard,
		gearCard = gearCard,
		tokensLabel = tokensLabel,
		oreLabel = oreLabel,
		emblemsDot = notifyDot(emblemsCard),
		gearDot = notifyDot(gearCard),
		soonVersion = 0,
	}

	-- A tap on ASCENSIONS says it's coming.
	ascensionsCard.Activated:Connect(function()
		SoundPlayer.play("ui_error")
		hub.soonVersion += 1
		local mine = hub.soonVersion
		local old = ascensionsCard:FindFirstChild("Soon")
		if old then
			old:Destroy()
		end
		local pop = cardText("Soon", "COMING SOON!", COLORS.GoldLight, 0.3, 0.14, ascensionsCard)
		pop.ZIndex = 10
		pop.Rotation = -6
		local scale = Instance.new("UIScale")
		scale.Scale = 0.5
		scale.Parent = pop
		TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.delay(1.2, function()
			if hub.soonVersion == mine then
				pop:Destroy()
			end
		end)
	end)

	return hub
end

-- New numbers from the server.
function UpgradeHub.setData(hub: UpgradeHub, view: PlayerView)
	hub.tokensLabel.Text = `TOKENS {SuperheroTheme.withCommas(view.emblemTokens)}`
	local bare = false
	for _, heroId in view.team do
		if view.heroes[heroId] and view.emblems[heroId] == nil then
			bare = true
		end
	end
	hub.emblemsDot.Visible = bare and view.emblemTokens > 0
	hub.oreLabel.Text = `ORE {SuperheroTheme.withCommas(view.ore)}`
	hub.gearDot.Visible = view.reforge ~= nil
end

return UpgradeHub
