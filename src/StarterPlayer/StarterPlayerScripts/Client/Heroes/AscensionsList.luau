--!strict
-- Heroes > UPGRADE > ASCENSIONS (docs/ASCENSION.md): the player's heroes that ascend (Rare to
-- Mythic), the ones ready to ascend first, then the ones still levelling (highest level first),
-- then the ascended ones. Each row shows the hero, the name it ascends into and where it stands
-- (an ASCEND button, LV 45 / 60 or ASCENDED). Tapping a row, or its ASCEND, opens the hero's details on its ascended form,
-- where ASCEND is (HeroesMenu does that).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)

type PlayerView = PlayerDataTypes.PlayerView

local COLORS = SuperheroTheme.COLORS

-- Over the UPGRADE pop-up (15), under the hero details (20).
local MODAL_Z = 17
-- A row's height, as a share of its width.
local ROW_HEIGHT = 0.11

export type Callbacks = {
	onPick: (heroId: string) -> (),
}

export type AscensionsList = {
	modal: SuperheroTheme.Modal,
	callbacks: Callbacks,
	list: ScrollingFrame,
	summary: TextLabel,
	view: PlayerView?,
	-- What the rows show (each hero, its level and whether it ascended): the rows are rebuilt only
	-- when it changes, not on every save update (gems change every wave), so a tap isn't lost.
	shown: string,
}

local AscensionsList = {}

-- 1 ready, 2 levelling, 3 ascended.
local function stage(hero: PlayerDataTypes.HeroSave): number
	if hero.ascended then
		return 3
	end
	return if hero.level >= HeroStats.ASCEND_LEVEL then 1 else 2
end

-- The heroes the list shows, in its order.
function AscensionsList.order(view: PlayerView): { string }
	local ids = {}
	for heroId, hero in view.heroes do
		if HeroDefinitions[heroId] and HeroStats.canAscend(heroId) and hero then
			table.insert(ids, heroId)
		end
	end
	table.sort(ids, function(a, b)
		local ha, hb = view.heroes[a], view.heroes[b]
		local sa, sb = stage(ha), stage(hb)
		if sa ~= sb then
			return sa < sb
		end
		if ha.level ~= hb.level then
			return ha.level > hb.level
		end
		return HeroDefinitions[a].name < HeroDefinitions[b].name
	end)
	return ids
end

-- How many heroes are ready to ascend now (level and gems), for the UPGRADE card's dot.
function AscensionsList.readyCount(view: PlayerView): number
	local count = 0
	for heroId, hero in view.heroes do
		if HeroDefinitions[heroId] and HeroStats.ascendProblem(heroId, hero, view.gems) == nil then
			count += 1
		end
	end
	return count
end

local function row(list: AscensionsList, heroId: string, index: number, view: PlayerView)
	local def = HeroDefinitions[heroId]
	local hero = view.heroes[heroId]
	local ascended = hero.ascended == true
	local ready = not ascended and hero.level >= HeroStats.ASCEND_LEVEL
	local function pick()
		SoundPlayer.play("ui_click")
		list.callbacks.onPick(heroId)
	end
	local button = Instance.new("TextButton")
	button.Name = heroId
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = if ascended
		then COLORS.PurpleDeep
		elseif ready then Color3.fromRGB(52, 40, 96)
		else COLORS.Inset
	button.BackgroundTransparency = 0.15
	button.BorderSizePixel = 0
	button.LayoutOrder = index
	button.Size = UDim2.new(1, -8, ROW_HEIGHT, 0)
	button.SizeConstraint = Enum.SizeConstraint.RelativeXX
	button.ZIndex = MODAL_Z + 2
	button.Parent = list.list
	SuperheroTheme.corner(button, 3)
	SuperheroTheme.stroke(button, if ready then COLORS.PurpleLight else COLORS.Steel, if ready then 2.5 else 1.5)

	local portrait = MenuKit.portrait("Art", UDim2.fromScale(0.01, 0.06), UDim2.fromScale(0.12, 0.88), button, true)
	portrait.ZIndex = MODAL_Z + 3
	MenuKit.showArt(portrait, heroId, true, false)

	local name = SuperheroTheme.text(
		"Name",
		string.upper(HeroStats.displayName(heroId, ascended)),
		COLORS.White,
		UDim2.fromScale(0.15, 0.1),
		UDim2.fromScale(0.55, 0.4),
		button,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.6, zIndex = MODAL_Z + 3 }
	)
	name.ZIndex = MODAL_Z + 3
	local into = SuperheroTheme.text(
		"Into",
		if ascended
			then `ONCE {string.upper(def.name)}`
			else `ASCENDS INTO {string.upper(HeroStats.displayName(heroId, true))}`,
		if ascended then COLORS.Muted else COLORS.PurpleLight,
		UDim2.fromScale(0.15, 0.55),
		UDim2.fromScale(0.55, 0.3),
		button,
		{ align = Enum.TextXAlignment.Left, strokeThickness = 1.2, zIndex = MODAL_Z + 3 }
	)
	into.ZIndex = MODAL_Z + 3
	if ready then
		-- The details it opens have the ASCEND that spends the gems.
		local ascend = SuperheroTheme.arcadeButton({
			name = "Ascend",
			text = "ASCEND",
			position = UDim2.fromScale(0.985, 0.5),
			size = UDim2.fromScale(0.2, 0.68),
			anchor = Vector2.new(1, 0.5),
			parent = button,
			palette = SuperheroTheme.BUTTONS.Purple,
			zIndex = MODAL_Z + 3,
		})
		ascend.root.Activated:Connect(pick)
	else
		local status = SuperheroTheme.text(
			"Status",
			if ascended then "ASCENDED" else `LV {hero.level} / {HeroStats.ASCEND_LEVEL}`,
			if ascended then COLORS.PurpleLight else COLORS.Muted,
			UDim2.fromScale(0.72, 0.25),
			UDim2.fromScale(0.26, 0.5),
			button,
			{ align = Enum.TextXAlignment.Right, strokeThickness = 1.6, zIndex = MODAL_Z + 3 }
		)
		status.ZIndex = MODAL_Z + 3
	end

	button.Activated:Connect(pick)
end

local function refresh(list: AscensionsList)
	local view = list.view
	if view == nil then
		return
	end
	local ids = AscensionsList.order(view)
	local ascendedCount = 0
	local parts = {}
	for _, heroId in ids do
		local hero = view.heroes[heroId]
		table.insert(parts, `{heroId}:{hero.level}:{hero.ascended == true}`)
		if hero.ascended then
			ascendedCount += 1
		end
	end
	local shown = table.concat(parts, ",")
	if shown ~= list.shown then
		list.shown = shown
		for _, child in list.list:GetChildren() do
			if child:IsA("GuiButton") then
				child:Destroy()
			end
		end
		for index, heroId in ids do
			row(list, heroId, index, view)
		end
	end
	list.summary.Text = if #ids == 0
		then "NO HEROES THAT ASCEND YET: RECRUIT RARE TO MYTHIC HEROES"
		else `{ascendedCount} / {#ids} ASCENDED  •  LEVEL {HeroStats.ASCEND_LEVEL} AND {SuperheroTheme.withCommas(
			HeroStats.ASCEND_COST
		)} GEMS EACH  •  YOU HAVE {SuperheroTheme.withCommas(view.gems)} GEMS`
end

function AscensionsList.create(parent: Frame, callbacks: Callbacks): AscensionsList
	local modal = SuperheroTheme.modal({
		name = "Ascensions",
		title = "ASCENSIONS",
		parent = parent,
		size = UDim2.fromScale(0.7, 0.78),
		showBack = true,
	})
	modal.shade.ZIndex = MODAL_Z
	local content = modal.content

	local summary = SuperheroTheme.text(
		"Summary",
		"",
		COLORS.OffWhite,
		UDim2.fromScale(0, 0),
		UDim2.fromScale(1, 0.06),
		content,
		{ strokeThickness = 1.2, zIndex = MODAL_Z + 2 }
	)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = UDim2.fromScale(0, 0.08)
	scroll.Size = UDim2.fromScale(1, 0.92)
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = COLORS.PurpleLight
	scroll.ZIndex = MODAL_Z + 1
	scroll.Parent = content
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = scroll

	return {
		modal = modal,
		callbacks = callbacks,
		list = scroll,
		summary = summary,
		view = nil,
		shown = "",
	}
end

function AscensionsList.open(list: AscensionsList, view: PlayerView)
	list.view = view
	refresh(list)
	list.list.CanvasPosition = Vector2.zero
	list.modal.shade.Visible = true
	list.modal.panelScale.Scale = 0.92
	TweenService:Create(list.modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
end

function AscensionsList.close(list: AscensionsList)
	list.modal.shade.Visible = false
end

function AscensionsList.isOpen(list: AscensionsList): boolean
	return list.modal.shade.Visible
end

function AscensionsList.setData(list: AscensionsList, view: PlayerView)
	list.view = view
	if list.modal.shade.Visible then
		refresh(list)
	end
end

return AscensionsList
