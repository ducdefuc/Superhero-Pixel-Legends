--!strict
-- SKINS (docs/EMPEROR_GOD.md, "The skin"): the popup the hero details' SKINS button opens, over HEROES
-- and the details. A card for the hero's own look and one for each of its skins (SkinDefinitions): the
-- picture, what it adds and EQUIP. It asks the server (PlayerData "WearSkin") and closes once the hero
-- has changed, so the details show the new look. A skin that waits sealed in the BAG is used there first, and
-- GET SKIN on one the player doesn't have goes to its banner in the SHOP, or to the New Year event's window.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local EventOffers = require(ReplicatedStorage.Features.Shop.EventOffers)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local Skins = require(ReplicatedStorage.Features.Skins.Skins)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView

local COLORS = SuperheroTheme.COLORS

-- With AscendModal: above LevelUpModal (45).
local MODAL_Z = 47
-- What the server takes for "no skin".
local NONE = ""
-- No answer after this long (the server refused): the player can try again.
local ANSWER_TIME = 5
-- A card's width at most, as a share of the window (more than two share it out), and the gap between two.
local CARD_WIDTH = 0.36
local CARD_GAP = 0.04
local PAL_EQUIP = SuperheroTheme.BUTTONS.Green
local PAL_EQUIPPED = SuperheroTheme.BUTTONS.Slate
local PAL_BAG = SuperheroTheme.BUTTONS.Gold
local PAL_GET = SuperheroTheme.BUTTONS.Green
local PAL_DISABLED = SuperheroTheme.BUTTONS.Disabled

export type Callbacks = {
	-- Puts `skinId` on the hero, or takes its skin off with "".
	onWear: (heroId: string, skinId: string) -> (),
	-- USE IN BAG on a sealed skin: closes HEROES and opens the BAG on its heroes.
	onBag: () -> (),
	-- GET SKIN: closes HEROES and opens the SHOP on the skin's banner.
	onGet: (skinId: string) -> (),
}

type Card = {
	-- "" for the hero's own look.
	skinId: string,
	button: SuperheroTheme.ArcadeButton,
	stroke: UIStroke,
}

export type SkinsModal = {
	modal: SuperheroTheme.Modal,
	callbacks: Callbacks,
	row: Frame,
	note: TextLabel,
	cards: { Card },
	heroId: string?,
	view: PlayerView?,
	-- The skin sent to the server and not answered yet ("" for none), and which question it was.
	pending: string?,
	asked: number,
}

local SkinsModal = {}

-- Whether a skin the player doesn't own yet waits in the BAG.
local function sealed(view: PlayerView, skinId: string): boolean
	return skinId ~= NONE and not view.skins[skinId] and (view.skinItems[skinId] or 0) > 0
end

-- Whether the SHOP sells a skin now, on its own: always in SKINS, or while its event runs.
local function onSale(skinId: string): boolean
	local offer = EventOffers.ofSkin(skinId)
	return offer ~= nil and EventOffers.left(offer) ~= 0
end

-- Where a skin on sale is sold.
local function place(skinId: string): string
	local offer = EventOffers.ofSkin(skinId)
	return if offer and EventOffers.tabOf(offer) == EventOffers.NEW_YEAR_TAB then "NEW YEAR EVENT" else "SHOP"
end

local function refresh(popup: SkinsModal)
	local heroId, view = popup.heroId, popup.view
	if heroId == nil or view == nil then
		return
	end
	local hero = view.heroes[heroId]
	local worn = if hero then hero.skin or NONE else nil
	-- The first of its skins the player doesn't have.
	local missing: string? = nil
	for _, card in popup.cards do
		local has = card.skinId == NONE or view.skins[card.skinId] == true
		if not has and not sealed(view, card.skinId) then
			missing = missing or card.skinId
		end
		card.stroke.Color = if worn == card.skinId then COLORS.GoldLight else COLORS.Ink
		card.stroke.Thickness = if worn == card.skinId then 3 else 1.8
		if popup.pending == card.skinId then
			card.button.setText("EQUIPPING...")
			card.button.setPalette(PAL_DISABLED)
		elseif worn == card.skinId then
			card.button.setText("EQUIPPED")
			card.button.setPalette(PAL_EQUIPPED)
		elseif sealed(view, card.skinId) then
			card.button.setText(if hero then "USE IN BAG" else "IN YOUR BAG")
			card.button.setPalette(if hero then PAL_BAG else PAL_DISABLED)
		elseif not has and onSale(card.skinId) then
			card.button.setText("GET SKIN")
			card.button.setPalette(PAL_GET)
		else
			local waits = has and hero == nil and card.skinId ~= NONE
			card.button.setText(if waits then "OWNED" elseif has then "EQUIP" else "LOCKED")
			card.button.setPalette(if has and hero ~= nil and popup.pending == nil then PAL_EQUIP else PAL_DISABLED)
		end
	end
	local name = string.upper(HeroDefinitions[heroId].name)
	popup.note.Text = if hero == nil
		then `RECRUIT {name} TO WEAR A SKIN`
		elseif missing and onSale(missing) then `{string.upper(SkinDefinitions[missing].name)} IS ON SALE IN THE {place(
			missing
		)}`
		elseif missing then `LOCKED SKIN: FROM THE {SkinDefinitions[missing].from}`
		else "EQUIPPED IN EVERY MODE. EVERYONE SEES IT."
end

-- Asks for the card's skin, if the hero can put it on. One the player doesn't have is in the SHOP, with or
-- without its hero.
local function pick(popup: SkinsModal, skinId: string)
	local heroId, view = popup.heroId, popup.view
	local hero = if heroId and view then view.heroes[heroId] else nil
	if view and hero and sealed(view, skinId) then
		SoundPlayer.play("ui_click")
		popup.callbacks.onBag()
		return
	end
	if view and skinId ~= NONE and not view.skins[skinId] and not sealed(view, skinId) and onSale(skinId) then
		SoundPlayer.play("ui_click")
		popup.callbacks.onGet(skinId)
		return
	end
	if
		heroId == nil
		or view == nil
		or hero == nil
		or popup.pending ~= nil
		or (hero.skin or NONE) == skinId
		or (skinId ~= NONE and not view.skins[skinId])
	then
		SoundPlayer.play("ui_error")
		return
	end
	popup.pending = skinId
	popup.asked += 1
	local asked = popup.asked
	SoundPlayer.play("ui_click")
	refresh(popup)
	popup.callbacks.onWear(heroId, skinId)
	task.delay(ANSWER_TIME, function()
		if popup.pending ~= nil and popup.asked == asked then
			popup.pending = nil
			refresh(popup)
		end
	end)
end

local function buildCard(popup: SkinsModal, heroId: string, skinId: string, order: number, width: number): Card
	local skin = SkinDefinitions[skinId]
	local rarity = HeroDefinitions[heroId].look
	local plate = Instance.new("Frame")
	plate.Name = if skin then skinId else "Normal"
	plate.BackgroundColor3 = COLORS.White
	plate.BorderSizePixel = 0
	plate.LayoutOrder = order
	plate.Size = UDim2.fromScale(width, 1)
	plate.ZIndex = 6
	plate.Parent = popup.row
	SuperheroTheme.gradient(plate, COLORS.PlateTop, COLORS.Inset, 90)
	local stroke = SuperheroTheme.stroke(plate, COLORS.Ink, 1.8)

	local window = Instance.new("Frame")
	window.Name = "Window"
	window.BackgroundColor3 = COLORS.Inset
	window.BorderSizePixel = 0
	window.ClipsDescendants = true
	window.Position = UDim2.fromScale(0.05, 0.035)
	window.Size = UDim2.fromScale(0.9, 0.55)
	window.ZIndex = 6
	window.Parent = plate
	local glow = Instance.new("Frame")
	glow.Name = "Glow"
	glow.BorderSizePixel = 0
	glow.Size = UDim2.fromScale(1, 1)
	glow.ZIndex = 6
	glow.Parent = window
	local art = SuperheroTheme.icon("Art", "", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.92, 0.92), window, false)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.ZIndex = 8
	MenuKit.showArt(art, heroId, true, true, skinId)
	SuperheroTheme.styleRarityGlow(glow, rarity, true)
	SuperheroTheme.styleCard(glow, art, rarity, "Preview")

	SuperheroTheme.text(
		"Name",
		if skin then string.upper(skin.name) else "NORMAL",
		Skins.color(heroId, skinId):Lerp(COLORS.White, 0.35),
		UDim2.fromScale(0.05, 0.605),
		UDim2.fromScale(0.9, 0.09),
		plate,
		{ strokeThickness = 1.8, zIndex = 8 }
	)
	SuperheroTheme.text(
		"Gain",
		if skin then `+{math.round(skin.bonus * 100)}% HP AND ATTACK` else "NO BONUS",
		if skin then COLORS.EmeraldLight else COLORS.Muted,
		UDim2.fromScale(0.05, 0.705),
		UDim2.fromScale(0.9, 0.07),
		plate,
		{ strokeThickness = 1.4, zIndex = 8 }
	)
	local button = SuperheroTheme.arcadeButton({
		name = "Wear",
		text = "EQUIP",
		position = UDim2.fromScale(0.08, 0.8),
		size = UDim2.fromScale(0.84, 0.165),
		parent = plate,
		palette = PAL_EQUIP,
		zIndex = 8,
	})
	button.root.Activated:Connect(function()
		pick(popup, skinId)
	end)
	return { skinId = skinId, button = button, stroke = stroke }
end

function SkinsModal.create(parent: Frame, callbacks: Callbacks): SkinsModal
	local modal = SuperheroTheme.modal({
		name = "SkinsModal",
		title = "SKINS",
		parent = parent,
		size = UDim2.fromScale(0.6, 0.74),
	})
	modal.shade.ZIndex = MODAL_Z

	local row = Instance.new("Frame")
	row.Name = "Cards"
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromScale(0, 0.02)
	row.Size = UDim2.fromScale(1, 0.87)
	row.ZIndex = 6
	row.Parent = modal.content
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(CARD_GAP, 0)
	layout.Parent = row

	local note = SuperheroTheme.text(
		"Note",
		"",
		COLORS.Muted,
		UDim2.fromScale(0, 0.92),
		UDim2.fromScale(1, 0.065),
		modal.content,
		{ strokeThickness = 1.2, zIndex = 7 }
	)

	local popup: SkinsModal = {
		modal = modal,
		callbacks = callbacks,
		row = row,
		note = note,
		cards = {},
		heroId = nil,
		view = nil,
		pending = nil,
		asked = 0,
	}
	modal.closeButton.root.Activated:Connect(function()
		SkinsModal.close(popup)
	end)
	return popup
end

function SkinsModal.open(popup: SkinsModal, heroId: string, view: PlayerView)
	for _, child in popup.row:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	popup.heroId = heroId
	popup.view = view
	popup.pending = nil
	local skins = HeroArt.skins(heroId)
	local width = math.min(CARD_WIDTH, (1 - CARD_GAP * #skins) / (#skins + 1))
	popup.cards = { buildCard(popup, heroId, NONE, 0, width) }
	for index, skinId in skins do
		table.insert(popup.cards, buildCard(popup, heroId, skinId, index, width))
	end
	refresh(popup)
	popup.modal.shade.Visible = true
	popup.modal.panelScale.Scale = 0.92
	TweenService:Create(popup.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function SkinsModal.close(popup: SkinsModal)
	if popup.modal.shade.Visible then
		SoundPlayer.play("ui_modal_close")
	end
	popup.modal.shade.Visible = false
	popup.heroId = nil
	popup.pending = nil
end

function SkinsModal.isOpen(popup: SkinsModal): boolean
	return popup.modal.shade.Visible
end

-- New numbers from the server. Once the hero wears what was picked here, the popup closes.
function SkinsModal.setData(popup: SkinsModal, view: PlayerView)
	popup.view = view
	local heroId = popup.heroId
	if not popup.modal.shade.Visible or heroId == nil then
		return
	end
	local hero = view.heroes[heroId]
	if popup.pending ~= nil and hero and (hero.skin or NONE) == popup.pending then
		SoundPlayer.play("prog_equip")
		SkinsModal.close(popup)
		return
	end
	refresh(popup)
end

return SkinsModal
