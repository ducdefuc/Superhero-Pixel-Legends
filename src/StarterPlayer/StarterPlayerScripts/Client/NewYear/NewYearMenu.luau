--!strict
-- The New Year event's window (docs/NEW_YEAR_EVENT.md), from its button on the right of the battle (NewYearButton):
-- FIREWORKS, LIMITED SKINS and LIMITED HERO, a tab each on the window's top edge. There is one of it, made by
-- BattleView.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local NewYearConfig = require(ReplicatedStorage.Features.Events.NewYearConfig)
local EventOffers = require(ReplicatedStorage.Features.Shop.EventOffers)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local FireworksPage = require(script.Parent.FireworksPage)
local GiftPicker = require(script.Parent.Parent.Shop.GiftPicker)
local HeroPreviewModal = require(script.Parent.Parent.Summon.HeroPreviewModal)
local LimitedHeroPage = require(script.Parent.LimitedHeroPage)
local LimitedSkinsPage = require(script.Parent.LimitedSkinsPage)
local Moments = require(script.Parent.Moments)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local NewYearButton = require(script.Parent.NewYearButton)
local Rainbow = require(script.Parent.Parent.UI.Rainbow)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)

local C = Theme.COLORS
local at = UDim2.fromScale
local FIREWORKS, SKINS, HERO = 1, 2, 3

export type Callbacks = {
	-- It's about to open: closes every other menu.
	onOpen: () -> (),
	onClose: () -> (),
	-- Shows a hero a firework held (SummonMenu.showWon).
	showHero: Moments.ShowHero,
	-- Its button is there now, in FREE HERO's place, or no longer.
	onButton: (shown: boolean) -> (),
}

type Menu = {
	open: (skinId: string?) -> (),
	close: () -> (),
	isOpen: () -> boolean,
	setData: (view: PlayerDataTypes.PlayerView) -> (),
	setRestricted: (restricted: boolean) -> (),
	refused: (why: string) -> (),
	setLowered: (low: boolean) -> (),
}

local NewYearMenu = {}

local menu: Menu? = nil

-- `layers`: the HUD's, the menus' and the reveals'.
function NewYearMenu.create(layers: { hud: Frame, menu: Frame, reveal: Frame }, callbacks: Callbacks)
	local shop = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Shop") :: RemoteEvent
	local modal = Theme.modal({
		name = "NewYearMenu",
		title = "NEW YEAR",
		parent = layers.menu,
		size = at(0.86, 0.84),
	})
	local plaque = modal.titleLabel.Parent :: ImageLabel
	plaque.Visible = false
	-- The pages reach the frame.
	local pages = MoreKit.frame("Pages", at(-0.02 / 0.96, -0.065 / 0.91), at(1 / 0.96, 1 / 0.91), modal.content, 1)

	-- A hero's skills and numbers over the window, or with `skin` in it, and the words on its art. Built the first time.
	local preview: HeroPreviewModal.HeroPreviewModal? = nil
	local function showDetails(heroId: string, words: string, skin: string?)
		local shown = preview or HeroPreviewModal.create(layers.menu)
		preview = shown
		HeroPreviewModal.open(shown, heroId, words, skin)
	end

	local fireworks = FireworksPage.create(pages, {
		layer = layers.reveal,
		showHero = callbacks.showHero,
		showDetails = showDetails,
		onBuyPack = function(packId: string)
			shop:FireServer("BuyFireworks", packId)
		end,
	})
	local gifts: GiftPicker.GiftPicker
	local skins = LimitedSkinsPage.create(pages, function(offer: EventOffers.Offer)
		shop:FireServer("BuyOffer", offer.id)
	end, function(offer: EventOffers.Offer)
		gifts.open(offer.id, offer.name)
	end)
	local bundle = EventOffers.get("HappyHoganBundle") :: EventOffers.Offer
	local hero = LimitedHeroPage.create(pages, bundle, function(offer: EventOffers.Offer)
		shop:FireServer("BuyOffer", offer.id)
	end, function(skin: string?)
		showDetails(EventOffers.heroOf(bundle), if skin then "LIMITED SKIN" else "LIMITED HERO", skin)
	end)
	gifts = GiftPicker.create(modal.content, function(id: string, userId: number)
		shop:FireServer("Gift", id, userId)
	end)
	-- What the shop's server said no to, on the two selling pages.
	local note = Theme.text(
		"Note",
		"",
		C.CrimsonLight,
		at(0.03, 0.765),
		at(0.42, 0.055),
		pages,
		{ strokeThickness = 2, zIndex = 12 }
	)
	local noted = 0

	local shownPages: { [number]: { hide: () -> (), step: (dt: number) -> () } } = {
		[FIREWORKS] = fireworks,
		[SKINS] = skins,
		[HERO] = hero,
	}
	local tab = FIREWORKS
	local tabs: MoreKit.TabBar
	local function pick(index: number, skinId: string?)
		tab = index
		tabs.select(index)
		-- For the analytics (Analytics/ScreenReport).
		modal.shade:SetAttribute(
			"Page",
			if index == SKINS then "Skins" elseif index == HERO then "Hero" else "Fireworks"
		)
		note.Text = ""
		for other, page in shownPages do
			if other ~= index then
				page.hide()
			end
		end
		if index == SKINS then
			skins.show(skinId)
		elseif index == HERO then
			hero.show()
		else
			fireworks.show()
		end
	end
	tabs = MoreKit.tabBar(
		plaque.Parent :: Frame,
		{ "FIREWORKS", "LIMITED SKINS", "LIMITED HERO" },
		at(0.13, -0.052),
		at(0.74, 0.1),
		function(index: number)
			if index ~= tab then
				SoundPlayer.play("ui_tab")
				pick(index)
			end
		end
	)
	tabs.root.ZIndex = 12
	-- What's limited is in the rainbow's colors, on the dark tab; on the gold one white reads better.
	local rainbows =
		{ [SKINS] = Rainbow.paint(tabs.buttons[SKINS].label), [HERO] = Rainbow.paint(tabs.buttons[HERO].label) }

	local stepping: RBXScriptConnection? = nil
	local phase = 0
	local function step(dt: number)
		shownPages[tab].step(dt)
		phase = (phase + dt * 0.28) % 1
		local flow = Rainbow.flow(phase)
		for index, rainbow in rainbows do
			rainbow.Enabled = tab ~= index
			rainbow.Color = flow
		end
	end
	local function close()
		if not modal.shade.Visible then
			return
		end
		modal.shade.Visible = false
		if stepping then
			stepping:Disconnect()
			stepping = nil
		end
		gifts.close()
		if preview then
			HeroPreviewModal.close(preview)
		end
		for _, page in shownPages do
			page.hide()
		end
	end
	local function leave()
		if modal.shade.Visible then
			SoundPlayer.play("ui_modal_close")
			close()
			callbacks.onClose()
		end
	end
	modal.closeButton.root.Activated:Connect(leave)
	modal.shade.Activated:Connect(leave)

	local function open(skinId: string?)
		if not NewYearConfig.on() then
			return
		end
		callbacks.onOpen()
		if not modal.shade.Visible then
			SoundPlayer.play("ui_modal_open")
			modal.shade.Visible = true
			modal.panelScale.Scale = 0.92
			TweenService:Create(modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			stepping = RunService.RenderStepped:Connect(step)
		end
		pick(if skinId then SKINS else FIREWORKS, skinId)
	end
	local button = NewYearButton.create(layers.hud, function()
		open()
	end, callbacks.onButton)

	menu = {
		open = open,
		close = close,
		isOpen = function(): boolean
			return modal.shade.Visible
		end,
		setData = function(view: PlayerDataTypes.PlayerView)
			button.setData(view)
			local own = view.newYear
			if own then
				fireworks.setData(own)
			elseif modal.shade.Visible then
				-- The event just ended.
				leave()
			end
		end,
		setLowered = button.setLowered,
		setRestricted = fireworks.setRestricted,
		refused = function(why: string)
			if not modal.shade.Visible then
				return
			elseif tab == FIREWORKS then
				fireworks.refused(why)
				return
			end
			noted += 1
			local mine = noted
			note.Text = why
			task.delay(3, function()
				if mine == noted then
					note.Text = ""
				end
			end)
		end,
	}
end

-- Opens it at the fireworks, or at a skin it sells.
function NewYearMenu.open(skinId: string?)
	if menu then
		menu.open(skinId)
	end
end

function NewYearMenu.close()
	if menu then
		menu.close()
	end
end

function NewYearMenu.isOpen(): boolean
	return menu ~= nil and menu.isOpen()
end

-- Whether this skin is one of the event's, on sale now.
function NewYearMenu.sells(skinId: string): boolean
	local offer = EventOffers.ofSkin(skinId)
	return offer ~= nil and EventOffers.tabOf(offer) == EventOffers.NEW_YEAR_TAB and NewYearConfig.on()
end

function NewYearMenu.setData(view: PlayerDataTypes.PlayerView)
	if menu then
		menu.setData(view)
	end
end

-- A LIMITED EVENT! button is over ROUTINES (LimitedButton), or not: the event's button goes further down with it.
function NewYearMenu.setLowered(low: boolean)
	if menu then
		menu.setLowered(low)
	end
end

-- Paid random items are restricted for the player, or not (the shop's answer).
function NewYearMenu.setRestricted(restricted: boolean)
	if menu then
		menu.setRestricted(restricted)
	end
end

-- The shop's server said no while the window is open.
function NewYearMenu.refused(why: string)
	if menu then
		menu.refused(why)
	end
end

return NewYearMenu
