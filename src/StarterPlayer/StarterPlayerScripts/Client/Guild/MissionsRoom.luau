--!strict
-- MISSIONS: the day's own on one board and the week's, which the whole guild fills together, on the other. Its second
-- tab is CITY PATROL (PatrolBoard).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildClaims = require(ReplicatedStorage.Features.Guild.GuildClaims)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildPatrols = require(ReplicatedStorage.Features.Guild.GuildPatrols)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildKit = require(script.Parent.GuildKit)
local GuildTheme = require(script.Parent.GuildTheme)
local PatrolBoard = require(script.Parent.PatrolBoard)

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text
local LEFT = GuildKit.LEFT

type Row = {
	frame: Frame,
	-- ELITE's part of the VALOR it gives.
	bonus: (bonus: number) -> (),
	set: (done: number, goal: number, claimed: boolean, ready: boolean, note: string?) -> (),
}

local MissionsRoom = {}

-- A mission's note pinned to a board: what to do, how far it is, what it gives, and CLAIM once it's done.
local function pinned(
	board: Frame,
	index: number,
	name: string,
	prize: GuildConfig.Prize,
	valor: number,
	onClaim: () -> ()
): Row
	local note = GuildTheme.card(`Mission{index}`, at(0.03, 0.135 + (index - 1) * 0.213), at(0.94, 0.2), board, 8, 0.26)
	text(note, "Text", name, C.White, 0.03, 0.12, 0.66, 0.27, LEFT, 10)
	local meter = SuperheroTheme.meter({
		name = "Meter",
		position = at(0.03, 0.51),
		size = at(0.27, 0.33),
		parent = note,
		fillLight = C.CyanLight,
		fillMain = C.CobaltDeep,
		text = "",
		zIndex = 10,
	})
	local strip: Frame? = nil
	local shown = -1
	local function showPrize(bonus: number)
		if bonus == shown then
			return
		end
		shown = bonus
		if strip then
			strip:Destroy()
		end
		strip = GuildKit.prizeStrip(note, GuildKit.prizeParts(prize, valor, bonus), at(0.32, 0.46), at(0.45, 0.42), 10)
	end
	showPrize(0)
	local claim = MoreKit.button("Claim", "CLAIM", at(0.785, 0.17), at(0.19, 0.66), note, "Green", 11)
	claim.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		onClaim()
	end)
	local check = GuildKit.icon(note, "Check", UiIcons.Check, 0.88, 0.5, 0.56, 11)
	local mine = text(note, "Mine", "", LOOK.Soft, 0.78, 0.3, 0.2, 0.4, nil, 11)
	return {
		frame = note,
		bonus = showPrize,
		set = function(done: number, goal: number, claimed: boolean, ready: boolean, said: string?)
			meter.setValue(done / math.max(goal, 1))
			if meter.label then
				meter.label.Text = `{SuperheroTheme.withCommas(done)}/{SuperheroTheme.withCommas(goal)}`
			end
			if done >= goal then
				meter.setFillColor(C.EmeraldLight, C.EmeraldDeep)
			else
				meter.setFillColor(C.CyanLight, C.CobaltDeep)
			end
			claim.root.Visible = ready
			check.Visible = claimed
			mine.Visible = not ready and not claimed
			mine.Text = said or ""
			GuildTheme.trim(note, ready, if claimed then C.EmeraldLight else nil)
		end,
	}
end

function MissionsRoom.create(parent: Frame, context: GuildKit.Context): GuildKit.Page
	local frame = GuildKit.room(parent, "Missions", "", function()
		context.go("Headquarters")
	end)
	local boards = MoreKit.frame("Boards", at(0, 0), at(1, 1), frame, 5)
	local patrol = PatrolBoard.create(frame, context)
	local onPatrol = false
	local function show()
		boards.Visible, patrol.frame.Visible = not onPatrol, onPatrol
		if onPatrol then
			patrol.opened()
		end
	end
	local tabs = MoreKit.tabBar(frame, { "MISSIONS", "CITY PATROL" }, at(0.27, 0.03), at(0.46, 0.085), function(index)
		SoundPlayer.play("ui_click")
		onPatrol = index == 2
		show()
	end)
	GuildKit.besideBack(frame, tabs.root)
	tabs.select(1)
	show()
	local ask = MoreKit.button("Valor", "WHAT'S VALOR?", at(0.755, 0.03), at(0.165, 0.085), boards, "Blue", 10)
	ask.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		context.showValor()
	end)
	local function board(name: string, x: number): (Frame, TextLabel)
		local made = GuildTheme.card(name, at(x, 0.155), at(0.455, 0.81), boards, 6)
		text(made, "Title", name, LOOK.Gold, 0.035, 0.03, 0.5, 0.075, LEFT, 9)
		return made, text(made, "Left", "", LOOK.Soft, 0.55, 0.04, 0.415, 0.055, GuildKit.RIGHT, 9)
	end
	local today, dayLeft = board("TODAY", 0.035)
	local week, weekLeft = board("THE GUILD'S WEEK", 0.51)

	local daily: { [string]: Row } = {}
	for index, mission in GuildConfig.DAILY do
		daily[mission.id] = pinned(today, index, mission.text, mission.prize, mission.valor, function()
			-- Lighting the signal is the whole mission, and it pays by itself.
			context.send("Daily", mission.id)
		end)
	end
	local weekly: { [string]: Row } = {}
	for index, mission in GuildConfig.WEEKLY do
		weekly[mission.id] = pinned(
			week,
			index,
			mission.text,
			GuildConfig.WEEKLY_PRIZE,
			GuildConfig.WEEKLY_VALOR,
			function()
				context.send("Weekly", mission.id)
			end
		)
	end

	local function clock()
		local now = context.now()
		dayLeft.Text = `NEW ONES IN {GuildKit.time(86400 - now % 86400)}`
		local since = (now - GuildConfig.FIRST_MONDAY) % GuildConfig.WEEK
		weekLeft.Text = `ENDS IN {GuildKit.time(GuildConfig.WEEK - since)}`
		local view = context.view
		tabs.setNotify(2, view ~= nil and GuildPatrols.waiting(view.guild.patrols, now) > 0)
		if onPatrol then
			patrol.clock()
		end
	end
	local function update()
		local view, guild = context.view, context.guild
		if view == nil or guild == nil then
			return
		end
		local season = GuildRules.clock(context.now())
		local ready = false
		for _, row in daily do
			row.frame.Visible = false
		end
		for index, mission in GuildClaims.dailies(context.live()) do
			local row = daily[mission.id]
			local state = GuildClaims.daily(view.guild, mission, season.day)
			row.frame.Visible = true
			row.frame.Position = at(0.03, 0.135 + (index - 1) * 0.213)
			row.set(state.done, state.goal, state.claimed, state.ready)
			row.bonus(GuildClaims.bonus(view.guild, mission.valor))
			ready = ready or state.ready
		end
		for _, mission in GuildConfig.WEEKLY do
			local state = GuildClaims.weekly(view.guild, guild, mission, season.week)
			weekly[mission.id].bonus(GuildClaims.bonus(view.guild, GuildConfig.WEEKLY_VALOR))
			weekly[mission.id].set(
				state.done,
				state.goal,
				state.claimed,
				state.ready,
				`YOUR PART\n{SuperheroTheme.withCommas(state.mine)}/{SuperheroTheme.withCommas(state.part)}`
			)
			ready = ready or state.ready
		end
		tabs.setNotify(1, ready)
		if onPatrol then
			patrol.update()
		end
		clock()
	end
	return {
		frame = frame,
		room = "Missions",
		update = update,
		clock = clock,
		animate = function(elapsed: number)
			if onPatrol then
				patrol.animate(elapsed)
			end
		end,
		opened = function()
			if onPatrol then
				patrol.opened()
			end
		end,
		tab = function(index: number)
			onPatrol = index == 2
			tabs.select(index)
			show()
		end,
	}
end

return MissionsRoom
