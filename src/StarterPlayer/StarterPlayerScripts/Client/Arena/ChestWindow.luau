--!strict
-- MONDAY CHEST, over the arena: how it's earned and what it holds for each rank, yours in gold. A tap on the chest in
-- RANKS opens it. A chest that waits is opened here too.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaRules = require(ReplicatedStorage.Features.Arena.ArenaRules)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaKit = require(script.Parent.ArenaKit)
local ArenaTheme = require(script.Parent.ArenaTheme)

local C = SuperheroTheme.COLORS
local LOOK = ArenaTheme.COLORS
local at = UDim2.fromScale
-- The ranks' cards: where they start, and the space between two.
local CARDS_Y, GAP = 0.4, 0.012
-- The most kinds of things a chest holds.
local REWARDS = 3

local ChestWindow = {}

function ChestWindow.create(layer: Frame, context: ArenaKit.Context): ArenaKit.Window
	local window = ArenaKit.window(layer, "ArenaChest", "MONDAY CHEST", at(0.74, 0.76))
	local content = window.content
	local glow = ArenaKit.icon(content, "Glow", UiIcons.Pets.Sunburst, 0.15, 0.19, 0.52, 6)
	glow.ImageColor3 = LOOK.Gold
	glow.ImageTransparency = 0.6
	local box = ArenaKit.icon(content, "Box", UiIcons.Arena.Chest, 0.15, 0.19, 0.36, 7)
	local headline = ArenaKit.text(content, "Headline", "", LOOK.Gold, 0.3, 0.02, 0.68, 0.085, ArenaKit.LEFT)
	local line = ArenaKit.text(content, "Line", "", LOOK.Sand, 0.3, 0.125, 0.68, 0.06, ArenaKit.LEFT)
	local meter = SuperheroTheme.meter({
		name = "Fights",
		position = at(0.3, 0.225),
		size = at(0.68, 0.105),
		parent = content,
		fillLight = LOOK.Gold,
		fillMain = LOOK.Bronze,
		text = "",
		zIndex = 8,
	})
	local open = MoreKit.button("Open", "OPEN", at(0.3, 0.21), at(0.4, 0.14), content, "Green", 9)
	open.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		window.hide()
		context.send("Claim", "Chest")
	end)

	local count = #ArenaConfig.RANKS
	local width = (1 - GAP * (count - 1)) / count
	local cards: { Frame } = {}
	-- Marks the card of the player's own rank.
	local tags: { Frame } = {}
	for place, rank in ArenaConfig.RANKS do
		local card =
			ArenaTheme.card(rank.id, at((place - 1) * (width + GAP), CARDS_Y), at(width, 1 - CARDS_Y), content, 6)
		local crest, showCrest = ArenaKit.rankBadge(card, at(0.5, 0.04), at(0.8, 0.36), 9)
		crest.AnchorPoint = Vector2.new(0.5, 0)
		showCrest(place)
		ArenaKit.text(card, "Name", rank.name, rank.color:Lerp(C.White, 0.45), 0.06, 0.415, 0.88, 0.1)
		ArenaKit.prizeColumn(card, rank.chest, at(0.08, 0.545), at(0.84, 0.41), REWARDS, 9)
		cards[place] = card
		local tag = ArenaTheme.plate("Yours", at(0.22, -0.05), at(0.56, 0.1), card, 10)
		tag.BackgroundColor3 = Color3.fromRGB(255, 120, 130)
		SuperheroTheme.stroke(tag, LOOK.Gold, 2)
		ArenaKit.text(tag, "Text", "YOU", LOOK.Gold, 0.05, 0.12, 0.9, 0.76, nil, 11)
		tags[place] = tag
	end

	window.update = function()
		local view = context.view
		if view == nil then
			return
		end
		local arena = view.arena
		local waiting = arena.chest > 0
		local mine = if waiting then arena.chest else arena.rank
		for place, card in cards do
			ArenaTheme.trim(card, place == mine)
			tags[place].Visible = place == mine
		end
		box.Image = if waiting then UiIcons.Arena.ChestOpen else UiIcons.Arena.Chest
		open.root.Visible = waiting
		meter.track.Visible = not waiting
		local fights = math.min(arena.weekFights, ArenaConfig.CHEST_FIGHTS)
		meter.setValue(fights / ArenaConfig.CHEST_FIGHTS)
		if meter.label then
			meter.label.Text = `{fights} / {ArenaConfig.CHEST_FIGHTS} FIGHTS`
		end
		headline.Text = if waiting
			then `LAST WEEK'S CHEST IS READY`
			elseif fights >= ArenaConfig.CHEST_FIGHTS then "EARNED! IT OPENS ON MONDAY"
			else `FIGHT {ArenaConfig.CHEST_FIGHTS} TIMES THIS WEEK`
		line.Text = if waiting
			then `YOU EARNED IT AS {ArenaRules.rankAt(mine).name}`
			else "THE HIGHER YOUR RANK, THE MORE IT HOLDS"
	end
	window.animate = function(elapsed: number)
		glow.Rotation = elapsed * 14 % 360
	end
	return window
end

return ChestWindow
