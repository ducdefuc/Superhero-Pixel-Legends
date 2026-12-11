--!strict
-- Heroes > UPGRADE: the screen between the Heroes menu and its upgrade systems, a card for each, as
-- in the owner's recording (2026-12-10): ASCENSIONS (coming soon) and EMBLEMS, with the token count
-- and a red dot while a team hero has no emblem and there's a token to roll it with. Its back arrow
-- goes back to the Heroes menu. HeroesMenu switches between the screens.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

type PlayerView = PlayerDataTypes.PlayerView

local COLORS = SuperheroTheme.COLORS

-- The window's size, and the size of the Heroes window, whose title plaque, X and back arrow this
-- one's match (theirs are sized by the window).
local SIZE = Vector2.new(0.56, 0.5)
local HEROES_SIZE = Vector2.new(0.9, 0.84)

export type UpgradeHub = {
	modal: SuperheroTheme.Modal,
	emblemsCard: TextButton,
	ascensionsCard: TextButton,
	tokensLabel: TextLabel,
	emblemsDot: ImageLabel,
	soonVersion: number,
}

local UpgradeHub = {}

local function card(name: string, x: number, rim: Color3, top: Color3, bottom: Color3, parent: Frame): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.White
	button.BorderSizePixel = 0
	button.Position = UDim2.fromScale(x, 0.1)
	button.Size = UDim2.fromScale(0.44, 0.8)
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

function UpgradeHub.create(parent: Frame): UpgradeHub
	local modal = SuperheroTheme.modal({
		name = "Upgrade",
		title = "UPGRADE",
		parent = parent,
		size = UDim2.fromScale(SIZE.X, SIZE.Y),
		showBack = true,
	})
	local content = modal.content
	local grow = HEROES_SIZE / SIZE
	local chrome: { GuiObject } = { modal.titleLabel.Parent :: GuiObject, modal.closeButton.root }
	if modal.backButton then
		table.insert(chrome, modal.backButton.root)
	end
	for _, piece in chrome do
		piece.Size = UDim2.fromScale(piece.Size.X.Scale * grow.X, piece.Size.Y.Scale * grow.Y)
	end

	-- ASCENSIONS: not built yet.
	local ascensionsCard =
		card("Ascensions", 0.04, COLORS.SteelDeep, Color3.fromRGB(58, 44, 50), Color3.fromRGB(34, 26, 32), content)
	-- A yellow star.
	cardIcon(UiIcons.Spark, COLORS.GoldLight, ascensionsCard)
	cardText("Title", "ASCENSIONS", COLORS.White, 0.56, 0.14, ascensionsCard)
	cardText("Info", "COMING SOON", COLORS.Muted, 0.74, 0.09, ascensionsCard)

	-- EMBLEMS
	local emblemsCard =
		card("Emblems", 0.52, COLORS.PurpleLight, Color3.fromRGB(72, 50, 150), Color3.fromRGB(40, 26, 92), content)
	-- A crimson crest with a gold star, in its own colors.
	cardIcon(UiIcons.Emblem, COLORS.White, emblemsCard)
	cardText("Title", "EMBLEMS", COLORS.White, 0.56, 0.14, emblemsCard)
	local tokensLabel = cardText("Info", "TOKENS 0", COLORS.OffWhite, 0.74, 0.09, emblemsCard)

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
	dot.Parent = emblemsCard

	local hub: UpgradeHub = {
		modal = modal,
		emblemsCard = emblemsCard,
		ascensionsCard = ascensionsCard,
		tokensLabel = tokensLabel,
		emblemsDot = dot,
		soonVersion = 0,
	}

	-- A tap on ASCENSIONS says it's coming.
	ascensionsCard.Activated:Connect(function()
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
end

return UpgradeHub
