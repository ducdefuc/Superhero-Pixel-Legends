--!strict
-- A small switch in the corner of a hero's ultimate card (the hero details and the Heroes menu): it
-- flips the card between the hero's ultimate and its passive (Features/Heroes/Passives). A hero
-- without a passive yet says so. The card keeps showing the side last picked as the player moves
-- from hero to hero.
--
-- The description sits in a scroll box: its text is as big as fits (as TextScaled would make it),
-- but never smaller than a readable size; a longer text (Gauntlet Titan's six stones) scrolls.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local Passives = require(ReplicatedStorage.Features.Heroes.Passives)

local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS
-- The scroll bar's width, in pixels.
local SCROLL_BAR = 4
-- The description's biggest and smallest text, as lines that fill the box's height: it never
-- grows past 2.2 lines' worth, and scrolls rather than shrink past 4.4.
local MOST_LINES_BIG = 2.2
local FEWEST_LINES_SMALL = 4.4
-- Never smaller than this, in pixels (small phone screens).
local SMALLEST_TEXT = 9

export type Switch = {
	button: TextButton,
	label: TextLabel,
	nameLabel: TextLabel,
	descLabel: TextLabel,
	-- The scroll box the description sits in.
	scroll: ScrollingFrame,
	-- How the ultimate's name starts on this card ("ULT: " in the Heroes menu).
	ultimatePrefix: string,
	showingPassive: boolean,
	-- The hero the card shows, and whether as its ascended form.
	definition: HeroDefinitions.HeroDefinition?,
	ascended: boolean,
}

local AbilitySwitch = {}

-- Sizes the description's text: the biggest that fits the box, down to the readable smallest
-- (past which it scrolls), and goes back to the top.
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
		return TextService:GetTextSize(desc.Text, size, desc.Font, Vector2.new(width, math.huge)).Y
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
		-- No scrolling (and no scroll bar) for a text that fits.
		desc.Size = UDim2.new(1, -(SCROLL_BAR + 2), 1, 0)
		scroll.CanvasSize = UDim2.new()
	else
		-- Sized by hand: the label's AutomaticSize didn't grow inside the scroll box (it stopped
		-- at four lines in Studio, 2026-12-12).
		local tall = math.ceil(height(chosen)) + 2
		desc.Size = UDim2.new(1, -(SCROLL_BAR + 2), 0, tall)
		scroll.CanvasSize = UDim2.fromOffset(0, tall)
	end
	scroll.CanvasPosition = Vector2.zero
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
	return scroll
end

-- Fills the card with the side the switch is on.
local function fill(switch: Switch)
	local definition = switch.definition
	if definition == nil then
		return
	end
	if switch.showingPassive then
		local passive = definition.passive
		switch.nameLabel.Text = if passive then `PASSIVE: {string.upper(passive.name)}` else "PASSIVE"
		switch.descLabel.Text = if passive
			then string.upper(Passives.describe(passive, switch.ascended))
			else "THIS HERO'S PASSIVE IS COMING SOON."
	else
		switch.nameLabel.Text = switch.ultimatePrefix .. string.upper(definition.ultimate.name)
		switch.descLabel.Text = string.upper(HeroStats.describeUltimate(definition.ultimate))
	end
	switch.label.Text = if switch.showingPassive then "ULTIMATE" else "PASSIVE"
	switch.button.BackgroundColor3 = if switch.showingPassive then COLORS.CrimsonDeep else COLORS.PurpleDeep
	fit(switch)
end

-- Makes the switch on `card`, at `position` and `size` (scale, inside the card), for its name and
-- description labels.
function AbilitySwitch.new(options: {
	card: GuiObject,
	nameLabel: TextLabel,
	descLabel: TextLabel,
	position: UDim2,
	size: UDim2,
	zIndex: number,
	ultimatePrefix: string?,
}): Switch
	local button = Instance.new("TextButton")
	button.Name = "AbilitySwitch"
	button.Text = ""
	button.AutoButtonColor = true
	button.BackgroundColor3 = COLORS.PurpleDeep
	button.BorderSizePixel = 0
	button.Position = options.position
	button.Size = options.size
	button.ZIndex = options.zIndex
	button.Parent = options.card
	SuperheroTheme.corner(button, 3)
	SuperheroTheme.stroke(button, COLORS.GoldLight, 1.4)
	local label = SuperheroTheme.text(
		"Label",
		"PASSIVE",
		COLORS.White,
		UDim2.fromScale(0.08, 0.14),
		UDim2.fromScale(0.84, 0.72),
		button,
		{ strokeThickness = 1.2, zIndex = options.zIndex + 1 }
	)
	local switch: Switch = {
		button = button,
		label = label,
		nameLabel = options.nameLabel,
		descLabel = options.descLabel,
		scroll = makeScroll(options.descLabel),
		ultimatePrefix = options.ultimatePrefix or "",
		showingPassive = false,
		definition = nil,
		ascended = false,
	}
	button.Activated:Connect(function()
		switch.showingPassive = not switch.showingPassive
		fill(switch)
	end)
	-- The screen's size changed (or the card first showed): size the text again.
	switch.scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		fit(switch)
	end)
	return switch
end

-- Shows this hero on the card (its ascended passive with `ascended`), on the side last picked.
function AbilitySwitch.show(switch: Switch, definition: HeroDefinitions.HeroDefinition, ascended: boolean?)
	switch.definition = definition
	switch.ascended = ascended == true
	fill(switch)
end

return AbilitySwitch
