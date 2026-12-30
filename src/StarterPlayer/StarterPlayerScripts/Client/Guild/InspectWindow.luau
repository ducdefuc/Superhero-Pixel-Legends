--!strict
-- A guild looked at from outside, before joining it (the skyline) or on the ladder: its banner, level, how it takes
-- members, and everyone in it. The one button joins, asks, or takes the question back.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildTypes = require(ReplicatedStorage.Features.Guild.GuildTypes)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildKit = require(script.Parent.GuildKit)
local GuildText = require(script.Parent.GuildText)
local GuildTheme = require(script.Parent.GuildTheme)

type Detail = GuildTypes.Detail

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text
local LEFT, RIGHT = GuildKit.LEFT, GuildKit.RIGHT

local InspectWindow = {}

-- Returns the window, how to ask for a guild, and how its details arrive.
function InspectWindow.create(
	layer: Frame,
	context: GuildKit.Context
): (GuildKit.Window, (id: string) -> (), (detail: Detail) -> ())
	local window = GuildKit.window(layer, "GuildInspect", "", at(0.72, 0.76), 42)
	local content = window.content
	local wanted: string? = nil
	local detail: Detail? = nil

	local side = GuildTheme.pit("Side", at(0, 0.03), at(0.3, 0.77), content, 6)
	local banner, showBanner = GuildTheme.banner(at(0.5, 0.05), at(0.8, 0.62), side, 7)
	banner.AnchorPoint = Vector2.new(0.5, 0)
	local level = text(side, "Level", "", LOOK.Gold, 0.05, 0.7, 0.9, 0.1)
	local join = text(side, "Join", "", C.White, 0.05, 0.815, 0.9, 0.07)
	local least = text(side, "Least", "", LOOK.Soft, 0.05, 0.895, 0.9, 0.06)

	-- Four facts over the list.
	local function fact(index: number, name: string): TextLabel
		local x = 0.32 + (index - 1) * 0.172
		local plate = GuildTheme.pit(name, at(x, 0.03), at(0.164, 0.16), content, 6)
		text(plate, "Name", name, LOOK.Soft, 0.05, 0.12, 0.9, 0.27, nil, 7)
		return text(plate, "Value", "", C.White, 0.05, 0.44, 0.9, 0.42, nil, 7)
	end
	local members, power, leader, boss = fact(1, "MEMBERS"), fact(2, "POWER"), fact(3, "LEADER"), fact(4, "BOSS LEVEL")
	local list = MoreKit.list(content, at(0.32, 0.21), at(0.68, 0.59), window.scale, 0.09, 26, 62)
	local rows: { GuiObject } = {}

	local button = MoreKit.button("Act", "", at(0.32, 0.835), at(0.36, 0.15), content, "Green", 9)
	local act: (() -> ())? = nil
	button.root.Activated:Connect(function()
		if act then
			SoundPlayer.play("ui_click")
			act()
		else
			SoundPlayer.play("ui_error")
		end
	end)

	local function memberRow(member: GuildTypes.MemberView, order: number)
		local row = GuildTheme.plate(`Member{order}`, UDim2.new(), UDim2.fromOffset(10, 10), list.frame, 6)
		row.LayoutOrder = order
		GuildKit.portrait(row, at(0.008, 0.08), at(0.09, 0.84), 7)(member.icon)
		text(row, "Name", member.name, C.White, 0.1, 0.2, 0.36, 0.6, LEFT, 8)
		local role = if member.role == "Member" then "" else string.upper(member.role)
		text(row, "Role", role, GuildText.ROLE[member.role], 0.47, 0.25, 0.16, 0.5, nil, 8)
		text(row, "Level", `LV {member.level}`, LOOK.Soft, 0.64, 0.25, 0.12, 0.5, nil, 8)
		text(row, "Power", SuperheroTheme.powerText(member.power), LOOK.Gold, 0.77, 0.25, 0.21, 0.5, RIGHT, 8)
		table.insert(rows, row)
	end

	-- What the button does for this player.
	local function choose(card: GuildTypes.Card): (string, MoreKit.ButtonColor, (() -> ())?)
		local view = context.view
		local part = if view then view.guild else nil
		if part == nil or part.id ~= "" then
			return if part and part.id == card.id then "YOUR GUILD" else "", "Slate", nil
		end
		local invited = false
		for _, invite in part.invites do
			invited = invited or invite.id == card.id
		end
		if card.members >= card.slots then
			return "FULL", "Slate", nil
		elseif invited or card.join == "Open" then
			return "JOIN", "Green", function()
				context.send("Join", card.id)
			end
		elseif part.asked[card.id] then
			return "TAKE BACK", "Red", function()
				context.send("Withdraw", card.id)
			end
		elseif card.join == "Request" then
			return "ASK TO JOIN", "Green", function()
				context.send("Join", card.id)
			end
		end
		return "INVITE ONLY", "Slate", nil
	end

	local function update()
		local shown = detail
		local label, color, does = "", "Slate" :: MoreKit.ButtonColor, nil :: (() -> ())?
		if shown then
			label, color, does = choose(shown.card)
		end
		act = does
		button.root.Visible = label ~= ""
		button.setText(label)
		button.setPalette(MoreKit.PALETTES[color])
	end
	window.update = update

	local function show(new: Detail)
		if new.card.id ~= wanted then
			return
		end
		detail = new
		local card = new.card
		window.titleLabel.Text = card.name
		showBanner(card.banner)
		banner.Visible = true
		level.Text = `LEVEL {card.level}`
		local how = GuildText.JOIN[card.join]
		join.Text, join.TextColor3 = how.name, how.color
		least.Text = if card.leastPower > 0 then `FROM {SuperheroTheme.withCommas(card.leastPower)} POWER` else ""
		members.Text = `{card.members}/{card.slots}`
		power.Text = GuildText.short(card.power)
		leader.Text = card.leader
		boss.Text = tostring(card.bossLevel)
		for _, row in rows do
			row:Destroy()
		end
		table.clear(rows)
		for order, member in new.members do
			memberRow(member, order)
		end
		list.layout()
		update()
	end
	local function ask(id: string)
		if detail == nil or detail.card.id ~= id then
			detail = nil
			window.titleLabel.Text = "..."
			banner.Visible = false
			for _, label in { level, join, least, members, power, leader, boss } do
				label.Text = ""
			end
			for _, row in rows do
				row:Destroy()
			end
			table.clear(rows)
		end
		wanted = id
		window.show()
		context.send("Inspect", id)
	end
	return window, ask, show
end

return InspectWindow
