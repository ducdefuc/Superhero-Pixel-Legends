--!strict
-- The SWAP screen (owner, 2026-12-11): a pop-up over HEROES, opened by SWAP (or SWAP INTO TEAM in
-- the hero details) when the team is full.
-- - Top: the hero going in, with its level and power.
-- - The team, place by place, laid out as the battle shows the line: BACK RIGHT, BACK LEFT, FRONT
--   RIGHT, FRONT LEFT from left to right (TeamSlots). Tap the hero to swap out. The new hero takes
--   that hero's place.
-- - Bottom: the team's power before > after, and SWAP, which does it.
-- X, or a tap outside the window, closes it and changes nothing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local EmblemStats = require(ReplicatedStorage.Features.Emblems.EmblemStats)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PetStats = require(ReplicatedStorage.Features.Pets.PetStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView
type ArcadeButton = SuperheroTheme.ArcadeButton

local COLORS = SuperheroTheme.COLORS
local SLICES = UiIcons.Slices

local TeamSwap = {}

-- Over the HEROES window and the hero details (20), and the origin ring (30).
local SWAP_Z = 40
local CARD_GAP = 0.016

local GOLD: SuperheroTheme.ButtonPalette = {
	top = COLORS.GoldLight,
	mid = COLORS.Gold,
	deep = COLORS.GoldDeep,
	text = COLORS.White,
	slice = SLICES.Buttons.Gold,
}
local SLATE: SuperheroTheme.ButtonPalette = {
	top = COLORS.SlateLight,
	mid = COLORS.Slate,
	deep = COLORS.SlateDeep,
	text = COLORS.Muted,
	slice = SLICES.Buttons.Slate,
}

type Card = {
	button: TextButton,
	stroke: UIStroke,
	art: ImageLabel,
	nameLabel: TextLabel,
	infoLabel: TextLabel,
	-- SWAP OUT, over the picked hero.
	outTag: Frame,
}

export type Callbacks = {
	-- SWAP: the new hero takes team place `index`.
	onSwap: (heroId: string, index: number) -> (),
}

export type TeamSwap = {
	modal: SuperheroTheme.Modal,
	callbacks: Callbacks,
	inArt: ImageLabel,
	inName: TextLabel,
	inInfo: TextLabel,
	inPower: TextLabel,
	cards: { Card },
	powerLabel: TextLabel,
	swapButton: ArcadeButton,
	-- The hero going in, the team (one entry per place) and the place picked to swap out.
	heroId: string?,
	team: { string },
	picked: number?,
	view: PlayerView?,
}

local function heroPower(view: PlayerView, heroId: string): number
	return HeroStats.teamPower(
		{ heroId },
		view.heroes,
		EmblemStats.heroBonuses(
			view.gear,
			view.emblems,
			view.heroes,
			PetStats.equippedPassive(view.pets, view.equippedPet)
		)
	)
end

local function teamPower(view: PlayerView, team: { string }): number
	return HeroStats.teamPower(
		team,
		view.heroes,
		EmblemStats.heroBonuses(
			view.gear,
			view.emblems,
			view.heroes,
			PetStats.equippedPassive(view.pets, view.equippedPet)
		)
	)
end

local function buildCard(index: number, parent: Frame): Card
	local width = (1 - CARD_GAP * (TeamSlots.SIZE - 1)) / TeamSlots.SIZE
	local button = Instance.new("TextButton")
	button.Name = `Place{index}`
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.White
	button.BorderSizePixel = 0
	-- As the battle shows the line, the front on the right (as in HEROES).
	button.Position = UDim2.fromScale((TeamSlots.SIZE - index) * (width + CARD_GAP), 0)
	button.Size = UDim2.fromScale(width, 1)
	button.ZIndex = 6
	button.Parent = parent
	SuperheroTheme.corner(button, 4)
	SuperheroTheme.gradient(button, COLORS.PlateTop, COLORS.Inset, 90)
	local stroke = SuperheroTheme.stroke(button, COLORS.SteelDeep, 2.2)

	-- The place's name, on a strip across the top.
	local strip = Instance.new("Frame")
	strip.Name = "Place"
	strip.BackgroundColor3 = COLORS.Track
	strip.BorderSizePixel = 0
	strip.Position = UDim2.fromScale(0.05, 0.03)
	strip.Size = UDim2.fromScale(0.9, 0.1)
	strip.ZIndex = 7
	strip.Parent = button
	SuperheroTheme.corner(strip, 2)
	SuperheroTheme.text(
		"Word",
		TeamSlots.NAMES[index] or `PLACE {index}`,
		if index <= 2 then COLORS.GoldLight else COLORS.OffWhite,
		UDim2.fromScale(0.05, 0.1),
		UDim2.fromScale(0.9, 0.8),
		strip,
		{ strokeThickness = 1.3, zIndex = 8 }
	)

	local art = MenuKit.portrait("Art", UDim2.fromScale(0.5, 0.45), UDim2.fromScale(0.84, 0.56), button, false)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.ZIndex = 7

	local nameLabel = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.04, 0.75),
		UDim2.fromScale(0.92, 0.1),
		button,
		{ strokeThickness = 1.4, zIndex = 8 }
	)
	local infoLabel = SuperheroTheme.text(
		"Info",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.04, 0.87),
		UDim2.fromScale(0.92, 0.09),
		button,
		{ strokeThickness = 1.3, zIndex = 8 }
	)

	local outTag = Instance.new("Frame")
	outTag.Name = "OutTag"
	outTag.AnchorPoint = Vector2.new(0.5, 0.5)
	outTag.Position = UDim2.fromScale(0.5, 0.45)
	outTag.Size = UDim2.fromScale(0.9, 0.13)
	outTag.BackgroundColor3 = COLORS.Crimson
	outTag.BorderSizePixel = 0
	outTag.Visible = false
	outTag.ZIndex = 10
	outTag.Parent = button
	SuperheroTheme.corner(outTag, 3)
	SuperheroTheme.stroke(outTag, COLORS.Ink, 1.6)
	SuperheroTheme.text(
		"Word",
		"SWAP OUT",
		COLORS.White,
		UDim2.fromScale(0.05, 0.12),
		UDim2.fromScale(0.9, 0.76),
		outTag,
		{ strokeThickness = 1.6, zIndex = 11 }
	)

	return {
		button = button,
		stroke = stroke,
		art = art,
		nameLabel = nameLabel,
		infoLabel = infoLabel,
		outTag = outTag,
	}
end

local function refresh(swap: TeamSwap)
	local view = swap.view
	local heroId = swap.heroId
	if view == nil or heroId == nil then
		return
	end
	local definition = HeroDefinitions[heroId]
	local hero = view.heroes[heroId]
	MenuKit.showArt(swap.inArt, heroId, true, false, if hero then hero.skin else nil)
	swap.inName.Text = string.upper(HeroStats.displayName(heroId, hero ~= nil and hero.ascended))
	local rarityColor = COLORS.Rarity[definition.rarity] or COLORS.OffWhite
	swap.inInfo.Text = `LV {if hero then hero.level else 1}   <font color="#{rarityColor:ToHex()}">{string.upper(
		definition.rarity
	)}</font>   {string.upper(definition.role)}`
	swap.inPower.Text = SuperheroTheme.withCommas(heroPower(view, heroId))

	for index, card in swap.cards do
		local memberId = swap.team[index]
		local member = if memberId and memberId ~= TeamSlots.OPEN then HeroDefinitions[memberId] else nil
		local picked = swap.picked == index
		card.outTag.Visible = picked
		card.stroke.Color = if picked then COLORS.CrimsonLight else COLORS.SteelDeep
		card.stroke.Thickness = if picked then 4 else 2.2
		card.art.ImageTransparency = if picked then 0.35 else 0
		if member and memberId then
			local save = view.heroes[memberId]
			MenuKit.showArt(card.art, memberId, true, true, if save then save.skin else nil)
			card.nameLabel.Text = string.upper(member.name)
			card.nameLabel.TextColor3 = COLORS.White
			card.infoLabel.Text =
				`LV {if save then save.level else 1}   POWER {SuperheroTheme.withCommas(heroPower(view, memberId))}`
		else
			MenuKit.showArt(card.art, nil, true, true)
			card.nameLabel.Text = "OPEN"
			card.nameLabel.TextColor3 = COLORS.Muted
			card.infoLabel.Text = ""
		end
	end

	local before = teamPower(view, swap.team)
	local picked = swap.picked
	if picked then
		local after = table.clone(swap.team)
		after[picked] = heroId
		local now = teamPower(view, after)
		local change = now - before
		local color = if change > 0
			then COLORS.EmeraldLight
			elseif change < 0 then COLORS.CrimsonLight
			else COLORS.OffWhite
		local sign = if change > 0 then "+" elseif change < 0 then "-" else ""
		swap.powerLabel.Text =
			`{SuperheroTheme.withCommas(before)} > <font color="#{color:ToHex()}">{SuperheroTheme.withCommas(now)} ({sign}{SuperheroTheme.withCommas(
				math.abs(change)
			)})</font>`
		swap.swapButton.setText("SWAP")
		swap.swapButton.setPalette(GOLD)
	else
		swap.powerLabel.Text = SuperheroTheme.withCommas(before)
		swap.swapButton.setText("PICK A HERO")
		swap.swapButton.setPalette(SLATE)
	end
end

-- Builds the SWAP screen (hidden) in `parent`, the menus' layer.
function TeamSwap.create(parent: Instance, callbacks: Callbacks): TeamSwap
	local modal = SuperheroTheme.modal({
		name = "TeamSwap",
		title = "SWAP",
		parent = parent,
		size = UDim2.fromScale(0.72, 0.8),
	})
	modal.shade.ZIndex = SWAP_Z
	local content = modal.content

	-- The hero going in.
	local banner = SuperheroTheme.panel({
		name = "SwapIn",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 0.22),
		parent = content,
		rimLight = COLORS.GoldLight,
		rimMid = COLORS.Gold,
		rimDeep = COLORS.GoldDeep,
		bodyTop = COLORS.Inset,
		bodyBottom = COLORS.Track,
		rimPixels = 2,
		rivets = false,
		zIndex = 4,
	})
	local body = banner.body
	local inArt = MenuKit.portrait("Art", UDim2.fromScale(0.015, 0.08), UDim2.fromScale(0.2, 0.84), body, true)
	inArt.ZIndex = 6
	SuperheroTheme.text(
		"Tag",
		"SWAP IN",
		COLORS.GoldLight,
		UDim2.fromScale(0.15, 0.1),
		UDim2.fromScale(0.25, 0.22),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.4, zIndex = 6 }
	)
	local inName = SuperheroTheme.text(
		"Name",
		"",
		COLORS.White,
		UDim2.fromScale(0.15, 0.34),
		UDim2.fromScale(0.5, 0.32),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 6 }
	)
	local inInfo = SuperheroTheme.text(
		"Info",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0.15, 0.7),
		UDim2.fromScale(0.5, 0.2),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 6 }
	)
	inInfo.RichText = true
	-- POWER, the bolt and the number under it, at the right.
	SuperheroTheme.text(
		"PowerTag",
		"POWER",
		COLORS.Muted,
		UDim2.fromScale(0.8, 0.14),
		UDim2.fromScale(0.18, 0.22),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 6 }
	)
	local powerIcon = SuperheroTheme.icon(
		"PowerIcon",
		UiIcons.Power,
		UDim2.fromScale(0.8, 0.62),
		UDim2.fromScale(0.04, 0.36),
		body,
		true
	)
	powerIcon.AnchorPoint = Vector2.new(0, 0.5)
	powerIcon.ZIndex = 6
	local inPower = SuperheroTheme.text(
		"Power",
		"",
		COLORS.GoldLight,
		UDim2.fromScale(0.845, 0.42),
		UDim2.fromScale(0.14, 0.4),
		body,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.8, zIndex = 6 }
	)

	SuperheroTheme.text(
		"Hint",
		"TAP THE TEAM HERO TO SWAP OUT",
		COLORS.OffWhite,
		UDim2.fromScale(0.15, 0.245),
		UDim2.fromScale(0.7, 0.055),
		content,
		{ strokeThickness = 1.4, zIndex = 5 }
	)

	local row = Instance.new("Frame")
	row.Name = "Team"
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromScale(0, 0.32)
	row.Size = UDim2.fromScale(1, 0.5)
	row.ZIndex = 5
	row.Parent = content
	local cards: { Card } = {}
	for index = 1, TeamSlots.SIZE do
		table.insert(cards, buildCard(index, row))
	end

	SuperheroTheme.text(
		"PowerTag",
		"TEAM POWER",
		COLORS.Muted,
		UDim2.fromScale(0, 0.85),
		UDim2.fromScale(0.3, 0.05),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.3, zIndex = 5 }
	)
	local powerLabel = SuperheroTheme.text(
		"TeamPower",
		"",
		COLORS.White,
		UDim2.fromScale(0, 0.91),
		UDim2.fromScale(0.6, 0.08),
		content,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = 5 }
	)
	powerLabel.RichText = true

	local swapButton = SuperheroTheme.arcadeButton({
		name = "Swap",
		text = "PICK A HERO",
		position = UDim2.fromScale(0.66, 0.85),
		size = UDim2.fromScale(0.34, 0.14),
		parent = content,
		palette = SLATE,
		zIndex = 6,
	})

	local swap: TeamSwap = {
		modal = modal,
		callbacks = callbacks,
		inArt = inArt,
		inName = inName,
		inInfo = inInfo,
		inPower = inPower,
		cards = cards,
		powerLabel = powerLabel,
		swapButton = swapButton,
		heroId = nil,
		team = {},
		picked = nil,
		view = nil,
	}

	for index, card in cards do
		card.button.Activated:Connect(function()
			local memberId = swap.team[index]
			if memberId and memberId ~= TeamSlots.OPEN then
				SoundPlayer.play("ui_click")
				swap.picked = index
				refresh(swap)
			end
		end)
	end
	swapButton.root.Activated:Connect(function()
		local heroId, picked = swap.heroId, swap.picked
		if heroId and picked then
			swap.modal.shade.Visible = false
			swap.heroId = nil
			swap.picked = nil
			callbacks.onSwap(heroId, picked)
		else
			SoundPlayer.play("ui_error")
		end
	end)
	modal.closeButton.root.Activated:Connect(function()
		TeamSwap.close(swap)
	end)
	modal.shade.Activated:Connect(function()
		TeamSwap.close(swap)
	end)

	return swap
end

-- Opens the screen for `heroId` going into `team` (one entry per place), nothing picked yet.
function TeamSwap.open(swap: TeamSwap, heroId: string, team: { string }, view: PlayerView)
	swap.heroId = heroId
	swap.team = TeamSlots.padded(team)
	swap.picked = nil
	swap.view = view
	refresh(swap)
	swap.modal.shade.Visible = true
	swap.modal.panelScale.Scale = 0.92
	TweenService:Create(swap.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function TeamSwap.close(swap: TeamSwap)
	if swap.modal.shade.Visible then
		SoundPlayer.play("ui_modal_close")
	end
	swap.modal.shade.Visible = false
	swap.heroId = nil
	swap.picked = nil
end

function TeamSwap.isOpen(swap: TeamSwap): boolean
	return swap.modal.shade.Visible
end

-- New numbers from the server (levels, gear): shown again, the pick kept.
function TeamSwap.setData(swap: TeamSwap, view: PlayerView)
	swap.view = view
	if TeamSwap.isOpen(swap) then
		refresh(swap)
	end
end

return TeamSwap
