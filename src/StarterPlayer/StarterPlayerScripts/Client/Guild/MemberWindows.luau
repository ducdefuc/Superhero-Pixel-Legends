--!strict
-- The windows over MEMBERS: requests to join, players here to invite, the log, and the leader's settings. One member is
-- MemberCard.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildTypes = require(ReplicatedStorage.Features.Guild.GuildTypes)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildKit = require(script.Parent.GuildKit)
local GuildText = require(script.Parent.GuildText)
local GuildTheme = require(script.Parent.GuildTheme)

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text
local LEFT, RIGHT = GuildKit.LEFT, GuildKit.RIGHT

export type MemberWindows = {
	all: { GuildKit.Window },
	requests: GuildKit.Window,
	invites: GuildKit.Window,
	log: GuildKit.Window,
	settings: GuildKit.Window,
	-- Players here without a guild.
	setNearby: (people: { GuildTypes.Person }) -> (),
}

local MemberWindows = {}

local function clear(rows: { GuiObject })
	for _, row in rows do
		row:Destroy()
	end
	table.clear(rows)
end

-- Someone in a list, with room on the right for buttons.
local function personRow(list: MoreKit.List, order: number, person: GuildTypes.Person | GuildTypes.Request): Frame
	local row = GuildTheme.plate(`Person{order}`, UDim2.new(), UDim2.fromOffset(10, 10), list.frame, 7)
	row.LayoutOrder = order
	GuildKit.portrait(row, at(0.01, 0.08), at(0.12, 0.84), 8)(person.icon)
	text(row, "Name", person.name, C.White, 0.125, 0.12, 0.42, 0.42, LEFT)
	local about = `LV {person.level}  •  {SuperheroTheme.powerText(person.power)} POWER`
	text(row, "About", about, LOOK.Soft, 0.125, 0.57, 0.42, 0.3, LEFT)
	return row
end

local function requestsWindow(layer: Frame, context: GuildKit.Context): GuildKit.Window
	local window = GuildKit.window(layer, "GuildRequests", "REQUESTS", at(0.6, 0.72))
	local content = window.content
	local empty = text(content, "Empty", "NOBODY'S WAITING", LOOK.Soft, 0.1, 0.42, 0.8, 0.1)
	local list = MoreKit.list(content, at(0.01, 0.04), at(0.98, 0.94), window.scale, 0.11, 40, 80)
	local rows: { GuiObject } = {}
	window.update = function()
		clear(rows)
		local guild = context.guild
		local requests = if guild then guild.requests else {}
		empty.Visible = #requests == 0
		for order, person in requests do
			local row = personRow(list, order, person)
			table.insert(rows, row)
			local yes = MoreKit.button("Yes", "ACCEPT", at(0.57, 0.16), at(0.2, 0.68), row, "Green", 9)
			local no = MoreKit.button("No", "DECLINE", at(0.785, 0.16), at(0.2, 0.68), row, "Red", 9)
			for button, action in { [yes] = "Accept", [no] = "Decline" } do
				button.root.Activated:Connect(function()
					SoundPlayer.play("ui_click")
					row.Visible = false
					context.send(action, person.userId)
				end)
			end
		end
		list.layout()
	end
	return window
end

local function invitesWindow(
	layer: Frame,
	context: GuildKit.Context
): (GuildKit.Window, (people: { GuildTypes.Person }) -> ())
	local window = GuildKit.window(layer, "GuildInvites", "INVITE", at(0.6, 0.72))
	local content = window.content
	text(content, "Hint", "PLAYERS HERE WITHOUT A GUILD", LOOK.Words, 0.1, 0.035, 0.8, 0.065)
	local empty = text(content, "Empty", "", LOOK.Soft, 0.1, 0.45, 0.8, 0.1)
	local list = MoreKit.list(content, at(0.01, 0.13), at(0.98, 0.85), window.scale, 0.11, 40, 80)
	local rows: { GuiObject } = {}
	return window,
		function(people: { GuildTypes.Person })
			clear(rows)
			empty.Text = if #people == 0 then "EVERYONE HERE HAS A GUILD" else ""
			for order, person in people do
				local row = personRow(list, order, person)
				table.insert(rows, row)
				local button = MoreKit.button("Invite", "INVITE", at(0.74, 0.16), at(0.24, 0.68), row, "Green", 9)
				button.root.Activated:Connect(function()
					SoundPlayer.play("ui_click")
					button.setText("INVITED")
					button.setPalette(MoreKit.PALETTES.Slate)
					context.send("Invite", person.userId)
				end)
			end
			list.layout()
		end
end

local function logWindow(layer: Frame, context: GuildKit.Context): GuildKit.Window
	local window = GuildKit.window(layer, "GuildLog", "LOG", at(0.62, 0.74))
	local list = MoreKit.list(window.content, at(0.01, 0.04), at(0.98, 0.94), window.scale, 0.062, 22, 46)
	local rows: { GuiObject } = {}
	window.update = function()
		clear(rows)
		local guild = context.guild
		local log = if guild then table.clone(guild.log) else {}
		table.sort(log, function(a, b)
			return a.at > b.at
		end)
		for order, entry in log do
			local row = GuildTheme.plate(`Entry{order}`, UDim2.new(), UDim2.fromOffset(10, 10), list.frame, 7)
			row.LayoutOrder = order
			text(row, "Text", GuildText.log(entry), LOOK.Words, 0.02, 0.2, 0.75, 0.6, LEFT)
			text(row, "Ago", GuildKit.ago(context.now() - entry.at), LOOK.Soft, 0.79, 0.24, 0.19, 0.52, RIGHT)
			table.insert(rows, row)
		end
		list.layout()
	end
	return window
end

local JOINS: { GuildConfig.Join } = { "Open", "Request", "Closed" }

local function settingsWindow(layer: Frame, context: GuildKit.Context): GuildKit.Window
	local window = GuildKit.window(layer, "GuildSettings", "SETTINGS", at(0.58, 0.66))
	local content = window.content
	local join: GuildConfig.Join = "Request"
	local step = 1
	local show: () -> ()
	text(content, "Who", "WHO CAN JOIN", LOOK.Gold, 0.05, 0.05, 0.9, 0.08)
	local buttons: { [string]: SuperheroTheme.ArcadeButton } = {}
	for index, id in JOINS do
		local button = MoreKit.button(
			id,
			GuildText.JOIN[id].name,
			at(0.04 + (index - 1) * 0.31, 0.15),
			at(0.3, 0.145),
			content,
			"Cobalt"
		)
		button.root.Activated:Connect(function()
			SoundPlayer.play("ui_tab")
			join = id
			show()
		end)
		buttons[id] = button
	end
	local about = text(content, "About", "", LOOK.Words, 0.05, 0.315, 0.9, 0.06)
	text(content, "Least", "LEAST POWER", LOOK.Gold, 0.05, 0.43, 0.9, 0.08)
	local less = MoreKit.button("Less", "-", at(0.2, 0.525), at(0.1, 0.135), content, "Blue")
	local more = MoreKit.button("More", "+", at(0.7, 0.525), at(0.1, 0.135), content, "Blue")
	local power = text(content, "Power", "", C.White, 0.31, 0.545, 0.38, 0.1)
	for button, by in { [less] = -1, [more] = 1 } do
		button.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			step = math.clamp(step + by, 1, #GuildConfig.POWER_STEPS)
			show()
		end)
	end
	local banner = MoreKit.button("Banner", "CHANGE BANNER", at(0.05, 0.79), at(0.43, 0.165), content, "Cobalt")
	banner.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		window.hide()
		context.changeBanner()
	end)
	local save = MoreKit.button("Save", "SAVE", at(0.52, 0.79), at(0.43, 0.165), content, "Green")
	save.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		window.hide()
		context.send("Settings", join, GuildConfig.POWER_STEPS[step])
	end)
	show = function()
		for id, button in buttons do
			button.setPalette(MoreKit.PALETTES[if id == join then "Gold" else "Cobalt"])
		end
		about.Text = GuildText.JOIN[join].about
		local least = GuildConfig.POWER_STEPS[step]
		power.Text = if least > 0 then SuperheroTheme.withCommas(least) else "ANY"
	end
	local base = window.show
	window.show = function()
		-- As the guild has them now.
		local guild = context.guild
		if guild then
			join = guild.card.join
			step = table.find(GuildConfig.POWER_STEPS, guild.card.leastPower) or 1
		end
		show()
		base()
	end
	return window
end

function MemberWindows.create(layer: Frame, context: GuildKit.Context): MemberWindows
	local requests, log, settings =
		requestsWindow(layer, context), logWindow(layer, context), settingsWindow(layer, context)
	local invites, setNearby = invitesWindow(layer, context)
	return {
		all = { requests, invites, log, settings },
		requests = requests,
		invites = invites,
		log = log,
		settings = settings,
		setNearby = setNearby,
	}
end

return MemberWindows
