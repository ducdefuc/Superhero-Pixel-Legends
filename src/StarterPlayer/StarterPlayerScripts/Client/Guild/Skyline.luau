--!strict
-- The night city for a player without a guild (docs/GUILDS.md): every tower is a guild, as tall as its level, with its
-- banner on it. A tap looks inside (InspectWindow). The guilds that invited the player and the ones they asked stand
-- first. CREATE A GUILD opens the banner designer (Founding), SEARCH finds one by its name.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildTypes = require(ReplicatedStorage.Features.Guild.GuildTypes)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildKit = require(script.Parent.GuildKit)
local GuildTheme = require(script.Parent.GuildTheme)

type Card = GuildTypes.Card

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text
local LOTS = GuildConfig.SKYLINE
-- Where the towers stand and how wide one is, as shares of the screen.
local GROUND = 0.765
local TOWER = 0.116
local FIRST_X, LAST_X = 0.15, 0.85

export type Skyline = {
	page: GuildKit.Page,
	-- The server's pick, or with `found` the one guild that was searched for.
	show: (cards: { Card }, found: boolean) -> (),
}

local Skyline = {}

function Skyline.create(parent: Frame, layer: Frame, context: GuildKit.Context): Skyline
	local frame = GuildKit.page("Skyline", parent)
	local sign = GuildTheme.sign(at(0.34, 0.022), at(0.32, 0.1), frame, 8, LOOK.Gold)
	text(sign, "Title", "FIND YOUR GUILD", C.White, 0.08, 0.2, 0.84, 0.6, nil, 9)
	local hint = text(frame, "Hint", "", LOOK.Words, 0.25, 0.128, 0.5, 0.036, nil, 8)

	local cards: { Card }? = nil
	local first = 1
	local update: () -> ()

	local lots = {}
	for index = 1, LOTS do
		local x = FIRST_X + (LAST_X - FIRST_X) * (index - 1) / (LOTS - 1)
		local lot = MoreKit.frame(`Lot{index}`, at(0, 0), at(1, 1), frame, 5)
		local tower = GuildTheme.tower(lot, x, GROUND, TOWER, 5)
		local plate = GuildTheme.sign(at(x - 0.085, GROUND + 0.004), at(0.17, 0.07), lot, 9, LOOK.Soft)
		local name = text(plate, "Name", "", C.White, 0.08, 0.18, 0.84, 0.62, nil, 10)
		local info = text(lot, "Info", "", LOOK.Words, x - 0.085, GROUND + 0.078, 0.17, 0.036)
		local tag = GuildTheme.sign(at(x - 0.055, GROUND - 0.075), at(0.11, 0.06), lot, 10, LOOK.Gold)
		local tagText = text(tag, "Text", "", LOOK.Gold, 0.08, 0.2, 0.84, 0.58, nil, 11)
		local tap = Instance.new("TextButton")
		tap.Name = "Tap"
		tap.Text = ""
		tap.BackgroundTransparency = 1
		tap.Position = at(x - 0.085, 0.17)
		tap.Size = at(0.17, 0.71)
		tap.ZIndex = 12
		tap.Parent = lot
		tap.Activated:Connect(function()
			local card = if cards then cards[first + index - 1] else nil
			if card then
				SoundPlayer.play("ui_click")
				context.inspect(card.id)
			end
		end)
		lots[index] = {
			frame = lot,
			show = function(card: Card?)
				lot.Visible = card ~= nil
				if card == nil then
					return
				end
				tower.show(card.id, card.level, card.banner)
				plate.ImageColor3 = GuildTheme.bright(card.banner.cloth)
				name.Text = card.name
				info.Text = `LV {card.level} • {card.members}/{card.slots}`
				local part = if context.view then context.view.guild else nil
				local invited = false
				for _, invite in if part then part.invites else {} do
					invited = invited or invite.id == card.id
				end
				local asked = part ~= nil and part.asked[card.id] ~= nil
				tag.Visible = invited or asked
				tagText.Text = if invited then "INVITED YOU" else "ASKED"
			end,
		}
	end

	local function turn(by: number)
		SoundPlayer.play("ui_tab")
		local all = if cards then #cards else 0
		local screens = math.max(math.ceil(all / LOTS), 1)
		first = ((first - 1) // LOTS + by) % screens * LOTS + 1
		update()
	end
	local before = MoreKit.button("Before", "<", at(0.012, 0.42), at(0.045, 0.12), frame, "Blue", 12)
	local after = MoreKit.button("After", ">", at(0.943, 0.42), at(0.045, 0.12), frame, "Blue", 12)
	before.root.Activated:Connect(function()
		turn(-1)
	end)
	after.root.Activated:Connect(function()
		turn(1)
	end)

	local found = MoreKit.button("Found", "CREATE A GUILD", at(0.34, 0.888), at(0.32, 0.094), frame, "Green", 12)
	found.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		context.go("Found")
	end)
	local searchButton = MoreKit.button("Search", "SEARCH", at(0.68, 0.895), at(0.15, 0.08), frame, "Blue", 12)

	-- SEARCH, by a guild's whole name.
	local window = GuildKit.window(layer, "GuildSearch", "SEARCH", at(0.46, 0.4))
	text(window.content, "Hint", "TYPE THE GUILD'S NAME", LOOK.Words, 0.1, 0.12, 0.8, 0.13)
	local box = GuildKit.input(window.content, "GUILD NAME", at(0.1, 0.31), at(0.8, 0.24), 7, GuildConfig.NAME_MOST)
	local go = MoreKit.button("Go", "SEARCH", at(0.3, 0.66), at(0.4, 0.26), window.content, "Green", 9)
	local function search()
		if box.Text ~= "" then
			SoundPlayer.play("ui_click")
			context.send("Search", box.Text)
		end
	end
	go.root.Activated:Connect(search)
	box.FocusLost:Connect(function(enter: boolean)
		if enter then
			search()
		end
	end)
	searchButton.root.Activated:Connect(window.show)

	update = function()
		local all = if cards then #cards else 0
		if first > all then
			first = 1
		end
		for index, lot in lots do
			lot.show(if cards then cards[first + index - 1] else nil)
		end
		before.root.Visible, after.root.Visible = all > LOTS, all > LOTS
		hint.Text = if cards == nil
			then "LOOKING OVER THE CITY..."
			elseif all == 0 then "NO GUILDS YET. BE THE FIRST!"
			else "TAP A TOWER TO LOOK INSIDE"
	end
	return {
		page = {
			frame = frame,
			update = update,
			opened = function()
				first = 1
			end,
		},
		show = function(new: { Card }, one: boolean)
			if one then
				if new[1] then
					window.hide()
					context.inspect(new[1].id)
				end
				return
			end
			cards = new
			update()
		end,
	}
end

return Skyline
