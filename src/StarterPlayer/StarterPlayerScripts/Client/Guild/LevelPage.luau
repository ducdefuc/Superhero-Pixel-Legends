--!strict
-- The guild's level: what it's at, how VALOR raises it, and the rewards each player gets once for the levels
-- (GuildConfig.MILESTONES).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildClaims = require(ReplicatedStorage.Features.Guild.GuildClaims)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildKit = require(script.Parent.GuildKit)
local GuildTheme = require(script.Parent.GuildTheme)

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text
local COLUMNS = 3

local LevelPage = {}

function LevelPage.create(parent: Frame, context: GuildKit.Context): GuildKit.Page
	local frame = GuildKit.room(parent, "Level", "GUILD LEVEL", function()
		context.go("Headquarters")
	end)
	local top = GuildTheme.card("Top", at(0.14, 0.155), at(0.72, 0.19), frame, 6)
	local level = text(top, "Level", "", LOOK.Gold, 0.03, 0.12, 0.94, 0.33)
	local meter = SuperheroTheme.meter({
		name = "Meter",
		position = at(0.04, 0.51),
		size = at(0.92, 0.2),
		parent = top,
		fillLight = LOOK.Gold,
		fillMain = C.GoldDeep,
		text = "",
		zIndex = 9,
	})
	text(top, "Note", "ALL MEMBERS' VALOR TOGETHER", LOOK.Soft, 0.05, 0.765, 0.9, 0.15)
	GuildKit.help(top, at(0.905, 0.12), at(0.07, 0.33), 10, context.showValor)

	local cards = {}
	for index, milestone in GuildConfig.MILESTONES do
		local column, row = (index - 1) % COLUMNS, (index - 1) // COLUMNS
		local card = GuildTheme.card(
			`Level{milestone.level}`,
			at(0.06 + column * 0.297, 0.37 + row * 0.185),
			at(0.286, 0.172),
			frame,
			6,
			0.28
		)
		text(card, "Name", `LEVEL {milestone.level}`, C.White, 0.05, 0.1, 0.5, 0.28, GuildKit.LEFT)
		GuildKit.prizeStrip(card, GuildKit.prizeParts(milestone.prize), at(0.05, 0.53), at(0.58, 0.26), 9)
		local claim = MoreKit.button("Claim", "CLAIM", at(0.65, 0.22), at(0.31, 0.56), card, "Green", 10)
		claim.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			context.send("Milestone", milestone.level)
		end)
		local check = GuildKit.icon(card, "Check", UiIcons.Check, 0.84, 0.5, 0.52, 10)
		cards[index] = { card = card, claim = claim, check = check, level = milestone.level }
	end
	local note = text(frame, "Mine", "", LOOK.Words, 0.15, 0.932, 0.7, 0.04)

	local function update()
		local view, guild = context.view, context.guild
		if view == nil or guild == nil then
			return
		end
		local reached, into, need = GuildRules.level(guild.xp)
		local most = reached >= GuildConfig.LEVEL_MOST
		level.Text = `LEVEL {reached}`
		meter.setValue(if most then 1 else into / need)
		if meter.label then
			meter.label.Text = if most
				then "THE HIGHEST LEVEL"
				else `{SuperheroTheme.withCommas(into)} / {SuperheroTheme.withCommas(need)} VALOR`
		end
		for _, made in cards do
			local state = GuildClaims.milestone(view.guild, guild, made.level)
			made.claim.root.Visible = state.ready
			made.check.Visible = state.claimed
			GuildTheme.trim(made.card, state.ready, if state.claimed then C.EmeraldLight else nil)
		end
		local given = view.guild.given
		note.Text = if given < GuildConfig.MILESTONE_VALOR
			then `GIVE YOUR GUILD {GuildConfig.MILESTONE_VALOR} VALOR TO CLAIM: {given}/{GuildConfig.MILESTONE_VALOR}`
			else ""
	end
	return { frame = frame, room = "Hall", update = update }
end

return LevelPage
