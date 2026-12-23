--!strict
-- A tactile Comic-Tech segmented switch (`ULTIMATE` | `PASSIVE`, and `TEAM-UP` for a hero who has
-- one, TeamUps) for a hero's ability card (used in both HeroDetailView and the Heroes menu dossier).
-- Makes it immediately obvious that each side can be viewed by clicking its tab, with 3D beveled
-- active styling, hover highlights, press feedback, and tab sound.
--
-- The description sits in a scroll box: its text is as big as fits (as TextScaled would make it),
-- but never smaller than a readable size; a longer text (Gauntlet Titan's six stones) scrolls. The
-- status effects it names show in their colors (StatusEffects.richText).
--
-- On the TEAM-UP side the name is underlined, and a tap on it opens the team-up's own screen
-- (`onTeamUp`, TeamUpModal).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local StatusEffects = require(ReplicatedStorage.Features.Battle.StatusEffects)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local Passives = require(ReplicatedStorage.Features.Heroes.Passives)
local TeamUpDefinitions = require(ReplicatedStorage.Features.TeamUps.TeamUpDefinitions)
local TeamUps = require(ReplicatedStorage.Features.TeamUps.TeamUps)

local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local StatusTip = require(script.Parent.Parent.UI.StatusTip)

local COLORS = SuperheroTheme.COLORS
local SCROLL_BAR = 4
local MOST_LINES_BIG = 2.2
local FEWEST_LINES_SMALL = 4.4
local SMALLEST_TEXT = 9
-- The gap between two tabs, as a share of the switch.
local TAB_GAP = 0.03
-- With three tabs, the room beside each word, in letters: a short word (ULT) still makes a tab wide
-- enough to tap.
local TAB_PADDING = 1.5

type TabVisual = {
	button: TextButton,
	face: Frame,
	grad: UIGradient,
	stroke: UIStroke,
	gleam: Frame,
	label: TextLabel,
	hovered: boolean,
}

export type Side = "Ultimate" | "Passive" | "TeamUp"

export type Switch = {
	root: Frame,
	ultTab: TabVisual,
	passiveTab: TabVisual,
	teamUpTab: TabVisual,
	nameLabel: TextLabel,
	descLabel: TextLabel,
	scroll: ScrollingFrame,
	ultimatePrefix: string,
	-- The side last picked. A hero without a team-up shows its ultimate for "TeamUp" (sideShown).
	side: Side,
	heroId: string?,
	definition: HeroDefinitions.HeroDefinition?,
	ascended: boolean,
	-- The team the hero would fight in, to say whether its team-up is on. Nil: it isn't said.
	team: { string }?,
	onChange: ((side: Side) -> ())?,
	-- Over the name while it's a team-up's.
	link: TextButton,
}

local AbilitySwitch = {}

-- Sizes the description's text: the biggest that fits the box, down to the readable smallest
-- (past which it scrolls). The scroll stays where it is.
local function fit(switch: Switch)
	local scroll = switch.scroll
	local desc = switch.descLabel
	local box = scroll.AbsoluteSize
	if box.Y <= 0 or box.X <= 0 then
		return
	end
	local width = box.X - SCROLL_BAR - 2
	local smallest = math.max(SMALLEST_TEXT, math.floor(box.Y / FEWEST_LINES_SMALL))
	local function height(size: number): number
		-- ContentText: the text without its color tags.
		return TextService:GetTextSize(desc.ContentText, size, desc.Font, Vector2.new(width, math.huge)).Y
	end
	local chosen, fits = smallest, false
	for size = math.floor(box.Y / MOST_LINES_BIG), smallest, -1 do
		if height(size) <= box.Y then
			chosen, fits = size, true
			break
		end
	end
	desc.TextSize = chosen
	if fits then
		desc.Size = UDim2.new(1, -(SCROLL_BAR + 2), 1, 0)
		scroll.CanvasSize = UDim2.new()
	else
		local tall = math.ceil(height(chosen)) + 2
		desc.Size = UDim2.new(1, -(SCROLL_BAR + 2), 0, tall)
		scroll.CanvasSize = UDim2.fromOffset(0, tall)
	end
end

-- Moves the description label into a scroll box in its place.
local function makeScroll(desc: TextLabel): ScrollingFrame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = `{desc.Name}Scroll`
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = desc.Position
	scroll.Size = desc.Size
	scroll.ZIndex = desc.ZIndex
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = SCROLL_BAR
	scroll.ScrollBarImageColor3 = COLORS.GoldLight
	scroll.CanvasSize = UDim2.new()
	scroll.Parent = desc.Parent
	desc.Parent = scroll
	desc.Position = UDim2.new()
	desc.Size = UDim2.new(1, -(SCROLL_BAR + 2), 1, 0)
	desc.TextScaled = false
	desc.TextWrapped = true
	desc.RichText = true
	StatusTip.attach(desc)
	return scroll
end

local function styleTab(tab: TabVisual, active: boolean, topColor: Color3, bottomColor: Color3)
	if active then
		tab.grad.Color = ColorSequence.new(topColor, bottomColor)
		tab.stroke.Color = COLORS.Ink
		tab.stroke.Thickness = 1.8
		tab.gleam.Visible = true
		tab.label.TextColor3 = COLORS.White
		tab.face.BackgroundTransparency = 0
	elseif tab.hovered then
		tab.grad.Color = ColorSequence.new(Color3.fromRGB(68, 84, 122), Color3.fromRGB(36, 46, 74))
		tab.stroke.Color = COLORS.SteelLight
		tab.stroke.Thickness = 1.5
		tab.gleam.Visible = false
		tab.label.TextColor3 = COLORS.White
		tab.face.BackgroundTransparency = 0
	else
		tab.grad.Color = ColorSequence.new(Color3.fromRGB(38, 48, 74), Color3.fromRGB(20, 26, 46))
		tab.stroke.Color = COLORS.Ink
		tab.stroke.Thickness = 1.4
		tab.gleam.Visible = false
		tab.label.TextColor3 = COLORS.Muted
		tab.face.BackgroundTransparency = 0
	end
end

local function sideShown(switch: Switch): Side
	local heroId = switch.heroId
	if switch.side == "TeamUp" and (heroId == nil or TeamUps.of(heroId) == nil) then
		return "Ultimate"
	end
	return switch.side
end

local function refreshTabs(switch: Switch)
	local side = sideShown(switch)
	styleTab(switch.ultTab, side == "Ultimate", Color3.fromRGB(255, 96, 108), COLORS.CrimsonDeep)
	styleTab(switch.passiveTab, side == "Passive", COLORS.PurpleLight, COLORS.PurpleDeep)
	styleTab(switch.teamUpTab, side == "TeamUp", COLORS.Cyan, COLORS.CyanDeep)
	if switch.onChange then
		switch.onChange(side)
	end
end

-- Two even tabs, or three for a hero with a team-up, across the whole switch. The three go by their
-- words' lengths, so the words come out the same size.
local function layoutTabs(switch: Switch)
	local heroId = switch.heroId
	local hasTeamUp = heroId ~= nil and TeamUps.of(heroId) ~= nil
	local tabs = { switch.ultTab, switch.passiveTab }
	switch.teamUpTab.button.Visible = hasTeamUp
	if hasTeamUp then
		table.insert(tabs, switch.teamUpTab)
	end
	local letters = 0
	for _, tab in tabs do
		letters += #tab.label.Text + TAB_PADDING
	end
	local x = 0
	for _, tab in tabs do
		local room = #tab.label.Text + TAB_PADDING
		local share = if hasTeamUp then room / letters else 1 / #tabs
		local word = if hasTeamUp then #tab.label.Text / room else 0.88
		local width = (1 - TAB_GAP * (#tabs - 1)) * share
		tab.button.Position = UDim2.fromScale(x, 0)
		tab.button.Size = UDim2.fromScale(width, 1)
		tab.label.Position = UDim2.fromScale((1 - word) / 2, 0.12)
		tab.label.Size = UDim2.fromScale(word, 0.76)
		x += width + TAB_GAP
	end
end

-- Fills the card with the active tab (Ultimate, Passive or Team-up).
local function fill(switch: Switch)
	refreshTabs(switch)
	local definition = switch.definition
	if definition == nil then
		return
	end
	local side = sideShown(switch)
	local heroId = switch.heroId
	local teamUp = if heroId then TeamUps.of(heroId) else nil
	local before = switch.descLabel.Text
	-- Only the team-up's name has tags.
	switch.nameLabel.RichText = side == "TeamUp"
	switch.link.Visible = side == "TeamUp"
	if side == "TeamUp" and heroId and teamUp then
		local team = switch.team
		local on = team ~= nil and TeamUps.activeFor(team, heroId) ~= nil
		local name = StatusEffects.escape(string.upper(teamUp.name))
		switch.nameLabel.Text = `<u>{name}</u>{if on then "  •  ON" else ""}`
		switch.nameLabel.TextColor3 = if on then COLORS.EmeraldLight else COLORS.CyanLight
		switch.descLabel.Text = StatusEffects.richText(TeamUps.describe(heroId) or "", true)
	elseif side == "Passive" then
		local passive = definition.passive
		switch.nameLabel.Text = if passive then string.upper(passive.name) else "PASSIVE"
		switch.nameLabel.TextColor3 = COLORS.PurpleLight
		switch.descLabel.Text = if passive
			then StatusEffects.richText(Passives.describe(passive, switch.ascended), true)
			else "THIS HERO'S PASSIVE IS COMING SOON."
	else
		local ultimate = if switch.ascended then HeroStats.ascendedUltimate(definition) else definition.ultimate
		switch.nameLabel.Text = switch.ultimatePrefix .. string.upper(ultimate.name)
		switch.nameLabel.TextColor3 = COLORS.GoldLight
		switch.descLabel.Text = StatusEffects.richText(HeroStats.describeUltimate(ultimate), true)
	end
	fit(switch)
	-- Only another description starts at the top: the menus fill the card again on every save update
	-- (every few seconds in a fight), which must not take a reader back up.
	if switch.descLabel.Text ~= before then
		switch.scroll.CanvasPosition = Vector2.zero
	end
end

local function makeTab(
	name: string,
	text: string,
	position: UDim2,
	size: UDim2,
	parent: Instance,
	zIndex: number
): TabVisual
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.Position = position
	button.Size = size
	button.ZIndex = zIndex
	button.Parent = parent

	local face = Instance.new("Frame")
	face.Name = "Face"
	face.BackgroundColor3 = COLORS.White
	face.BorderSizePixel = 0
	face.Size = UDim2.fromScale(1, 1)
	face.ClipsDescendants = true
	face.ZIndex = zIndex
	face.Parent = button
	SuperheroTheme.corner(face, 3)
	local grad = SuperheroTheme.gradient(face, COLORS.Slate, COLORS.SlateDeep, 90)
	local stroke = SuperheroTheme.stroke(face, COLORS.SteelDeep, 1.2)

	local gleam = Instance.new("Frame")
	gleam.Name = "Gleam"
	gleam.BackgroundColor3 = COLORS.White
	gleam.BackgroundTransparency = 0.68
	gleam.BorderSizePixel = 0
	gleam.Size = UDim2.new(1, 0, 0, 2)
	gleam.ZIndex = zIndex + 1
	gleam.Parent = face

	local label = SuperheroTheme.text(
		"Label",
		text,
		COLORS.White,
		UDim2.fromScale(0.06, 0.12),
		UDim2.fromScale(0.88, 0.76),
		face,
		{ strokeThickness = 1.4, zIndex = zIndex + 2 }
	)

	return {
		button = button,
		face = face,
		grad = grad,
		stroke = stroke,
		gleam = gleam,
		label = label,
		hovered = false,
	}
end

-- Builds the `[ ULTIMATE | PASSIVE | TEAM-UP ]` segmented switcher inside `options.card` (or any
-- header container) at `position` and `size`, wired to `nameLabel` and `descLabel`.
function AbilitySwitch.new(
	options: {
		card: GuiObject,
		nameLabel: TextLabel,
		descLabel: TextLabel,
		position: UDim2,
		size: UDim2,
		zIndex: number,
		ultimatePrefix: string?,
		ultimateLabel: string?,
		passiveLabel: string?,
		onChange: ((side: Side) -> ())?,
		-- The team-up's name was tapped. `team` is the one the hero is shown on, if any.
		onTeamUp: (teamUp: TeamUpDefinitions.TeamUp, team: { string }?) -> (),
	}
): Switch
	local root = Instance.new("Frame")
	root.Name = "AbilitySwitch"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Position = options.position
	root.Size = options.size
	root.ZIndex = options.zIndex
	root.Parent = options.card

	local ultTab = makeTab(
		"UltTab",
		options.ultimateLabel or "ULTIMATE",
		UDim2.fromScale(0, 0),
		UDim2.fromScale(0.485, 1),
		root,
		options.zIndex + 1
	)
	local passiveTab = makeTab(
		"PassiveTab",
		options.passiveLabel or "PASSIVE",
		UDim2.fromScale(0.515, 0),
		UDim2.fromScale(0.485, 1),
		root,
		options.zIndex + 1
	)
	local teamUpTab =
		makeTab("TeamUpTab", "TEAM-UP", UDim2.fromScale(0.68, 0), UDim2.fromScale(0.32, 1), root, options.zIndex + 1)

	local link = Instance.new("TextButton")
	link.Name = "TeamUpLink"
	link.BackgroundTransparency = 1
	link.Text = ""
	link.AutoButtonColor = false
	link.Size = UDim2.fromScale(1, 1)
	link.Visible = false
	link.Parent = options.nameLabel

	local switch: Switch = {
		root = root,
		ultTab = ultTab,
		passiveTab = passiveTab,
		teamUpTab = teamUpTab,
		nameLabel = options.nameLabel,
		descLabel = options.descLabel,
		scroll = makeScroll(options.descLabel),
		ultimatePrefix = options.ultimatePrefix or "",
		side = "Ultimate",
		heroId = nil,
		definition = nil,
		ascended = false,
		team = nil,
		onChange = options.onChange,
		link = link,
	}

	local function wireTab(tab: TabVisual, side: Side)
		tab.button.MouseEnter:Connect(function()
			tab.hovered = true
			if sideShown(switch) ~= side then
				SoundPlayer.play("ui_hover")
			end
			refreshTabs(switch)
		end)
		tab.button.MouseLeave:Connect(function()
			tab.hovered = false
			tab.face.Position = UDim2.fromOffset(0, 0)
			refreshTabs(switch)
		end)
		tab.button.MouseButton1Down:Connect(function()
			tab.face.Position = UDim2.fromOffset(0, 1)
		end)
		tab.button.MouseButton1Up:Connect(function()
			tab.face.Position = UDim2.fromOffset(0, 0)
		end)
		tab.button.Activated:Connect(function()
			if sideShown(switch) ~= side then
				SoundPlayer.play("ui_tab")
				switch.side = side
				fill(switch)
			end
		end)
	end

	wireTab(ultTab, "Ultimate")
	wireTab(passiveTab, "Passive")
	wireTab(teamUpTab, "TeamUp")
	link.MouseEnter:Connect(function()
		SoundPlayer.play("ui_hover")
		options.nameLabel.TextColor3 = COLORS.White
	end)
	link.MouseLeave:Connect(function()
		fill(switch)
	end)
	link.Activated:Connect(function()
		local heroId = switch.heroId
		local teamUp = if heroId then TeamUps.of(heroId) else nil
		if teamUp then
			options.onTeamUp(teamUp, switch.team)
		end
	end)
	layoutTabs(switch)

	switch.scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fit(switch)
	end)
	refreshTabs(switch)
	return switch
end

-- Shows this hero on the card (its ascended passive and ultimate with `ascended`), on the side last
-- picked. With `team` (hero ids), the TEAM-UP side says whether its partner is on it.
function AbilitySwitch.show(switch: Switch, heroId: string, ascended: boolean?, team: { string }?)
	switch.heroId = heroId
	switch.definition = HeroDefinitions[heroId]
	switch.ascended = ascended == true
	switch.team = team
	layoutTabs(switch)
	fill(switch)
end

return AbilitySwitch
