--!strict
-- MEMBERS, in the guild's hall: everyone in it with their role, VALOR this week and when they were last here. A tap
-- opens their player card, with what the player can do with them (MemberCard). Beside the list: requests, invitations, what happened, the
-- guild's settings and the way out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local GuildTypes = require(ReplicatedStorage.Features.Guild.GuildTypes)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildKit = require(script.Parent.GuildKit)
local GuildText = require(script.Parent.GuildText)
local GuildTheme = require(script.Parent.GuildTheme)

type MemberView = GuildTypes.MemberView

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text
local LEFT, RIGHT = GuildKit.LEFT, GuildKit.RIGHT

type Row = { frame: Frame, show: (member: MemberView) -> () }

local HallRoom = {}

function HallRoom.create(parent: Frame, context: GuildKit.Context): GuildKit.Page
	local frame = GuildKit.room(parent, "Hall", "MEMBERS", function()
		context.go("Headquarters")
	end)
	local board = GuildTheme.card("Board", at(0.04, 0.155), at(0.7, 0.81), frame, 6)
	local function heading(name: string, x: number, w: number, align: Enum.TextXAlignment?)
		text(board, name, name, LOOK.Soft, x, 0.022, w, 0.04, align)
	end
	heading("LAST HERE", 0.44, 0.15)
	heading("VALOR THIS WEEK", 0.6, 0.18)
	heading("POWER", 0.8, 0.165, RIGHT)
	local count = text(board, "Count", "", LOOK.Gold, 0.02, 0.018, 0.4, 0.048, LEFT)
	local list = MoreKit.list(board, at(0.012, 0.075), at(0.976, 0.905), context.scale, 0.074, 30, 74)

	local rows: { Row } = {}
	local function newRow(order: number): Row
		local row = GuildTheme.plate(`Member{order}`, UDim2.new(), UDim2.fromOffset(10, 10), list.frame, 7)
		row.LayoutOrder = order
		local outline = SuperheroTheme.stroke(row, C.Ink, 2)
		local face = GuildKit.portrait(row, at(0.008, 0.08), at(0.08, 0.84), 8)
		local name = text(row, "Name", "", C.White, 0.085, 0.12, 0.33, 0.44, LEFT)
		local role = text(row, "Role", "", C.White, 0.085, 0.58, 0.33, 0.3, LEFT)
		local seen = text(row, "Seen", "", LOOK.Soft, 0.43, 0.27, 0.15, 0.46)
		local valor = text(row, "Valor", "", LOOK.Words, 0.6, 0.24, 0.18, 0.52)
		local power = text(row, "Power", "", LOOK.Gold, 0.8, 0.24, 0.18, 0.52, RIGHT)
		local shown = 0
		GuildKit.veil(row, 13, function()
			context.manage(shown)
		end)
		return {
			frame = row,
			show = function(member: MemberView)
				shown = member.userId
				face(member.icon)
				name.Text = member.name
				role.Text = `{string.upper(member.role)}  •  LV {member.level}`
				role.TextColor3 = GuildText.ROLE[member.role]
				seen.Text = if member.online then "ONLINE" else GuildKit.ago(context.now() - member.seen)
				seen.TextColor3 = if member.online then C.EmeraldLight else LOOK.Soft
				valor.Text = SuperheroTheme.withCommas(member.weekValor)
				power.Text = SuperheroTheme.powerText(member.power)
				local me = context.me()
				outline.Color = if me and me.userId == member.userId then LOOK.Gold else C.Ink
			end,
		}
	end

	local function side(
		index: number,
		label: string,
		color: MoreKit.ButtonColor,
		onTap: () -> ()
	): SuperheroTheme.ArcadeButton
		local made =
			MoreKit.button(label, label, at(0.765, 0.165 + (index - 1) * 0.125), at(0.195, 0.1), frame, color, 9)
		made.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			onTap()
		end)
		return made
	end
	local invite = side(1, "INVITE", "Green", context.showInvites)
	local requests = side(2, "REQUESTS", "Cobalt", context.showRequests)
	local requestDot = GuildKit.dot(requests.root, 0.97, 0.08, 14)
	local settings = side(3, "SETTINGS", "Cobalt", context.showSettings)
	local log = side(4, "LOG", "Cobalt", context.showLog)
	local leave = MoreKit.button("Leave", "LEAVE GUILD", at(0.765, 0.875), at(0.195, 0.085), frame, "Red", 9)
	leave.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		local guild, me = context.guild, context.me()
		if guild == nil then
			return
		end
		local last = #guild.members <= 1
		context.ask({
			title = "LEAVE?",
			text = if last
				then `YOU'RE THE LAST ONE HERE:\n{guild.card.name} WILL BE GONE FOR GOOD`
				elseif me and me.role == "Leader" then `{guild.card.name} GETS A NEW LEADER`
				else `YOU LEAVE {guild.card.name}`,
			yes = "LEAVE",
			danger = true,
			onYes = function()
				context.send("Leave")
			end,
		})
	end)

	local function update()
		local guild, me = context.guild, context.me()
		if guild == nil then
			return
		end
		count.Text = `{guild.card.members}/{guild.card.slots} MEMBERS`
		for index, member in guild.members do
			local row = rows[index]
			if row == nil then
				row = newRow(index)
				rows[index] = row
			end
			row.frame.Visible = true
			row.show(member)
		end
		for index = #guild.members + 1, #rows do
			rows[index].frame.Visible = false
		end
		list.layout()
		-- Only what the player may use, without gaps.
		local manages = me ~= nil and GuildRules.manages(me.role)
		local leads = me ~= nil and me.role == "Leader"
		local place = 0
		for _, entry in
			{
				{ button = invite, on = manages },
				{ button = requests, on = manages },
				{ button = settings, on = leads },
				{ button = log, on = true },
			}
		do
			entry.button.root.Visible = entry.on
			if entry.on then
				entry.button.root.Position = at(0.765, 0.165 + place * 0.125)
				place += 1
			end
		end
		requests.setText(if #guild.requests > 0 then `REQUESTS {#guild.requests}` else "REQUESTS")
		requestDot.Visible = #guild.requests > 0
	end
	return { frame = frame, room = "Hall", update = update }
end

return HallRoom
