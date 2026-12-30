--!strict
-- VALOR, behind every "?" beside it: the two things it fills, the player's own pass and their guild's level, and where
-- it comes from, with GO to each. All the numbers are GuildConfig's.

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
local commas = SuperheroTheme.withCommas
local TIERS = GuildClaims.TIERS

local ValorWindow = {}

function ValorWindow.create(layer: Frame, context: GuildKit.Context): GuildKit.Window
	local window = GuildKit.window(layer, "GuildValor", "VALOR", at(0.74, 0.88))
	local content = window.content

	-- What it's for.
	GuildKit.icon(content, "Icon", UiIcons.Guild.Valor, 0.5, 0.19, 0.19, 9)
	local function fills(name: string, title: string, about: string, color: Color3, x: number)
		local card = GuildTheme.card(name, at(x, 0.05), at(0.41, 0.285), content, 6, 0.28)
		GuildTheme.trim(card, false, color)
		text(card, "Title", title, color, 0.05, 0.1, 0.9, 0.22)
		text(card, "About", about, C.White, 0.05, 0.4, 0.9, 0.16)
		local meter = SuperheroTheme.meter({
			name = "Meter",
			position = at(0.06, 0.65),
			size = at(0.88, 0.24),
			parent = card,
			fillLight = LOOK.Gold,
			fillMain = C.GoldDeep,
			text = "",
			zIndex = 9,
		})
		return function(share: number, words: string)
			meter.setValue(share)
			if meter.label then
				meter.label.Text = words
			end
		end
	end
	local showPass = fills("Pass", "YOUR PASS", "YOUR OWN VALOR ONLY", LOOK.Gold, 0.01)
	local showGuild = fills("Guild", "YOUR GUILD'S LEVEL", "ALL MEMBERS TOGETHER", C.CyanLight, 0.58)
	text(content, "Both", "ALL THE VALOR YOU EARN COUNTS FOR BOTH", LOOK.Words, 0.05, 0.355, 0.9, 0.05)

	-- Where it comes from.
	text(content, "How", "HOW TO EARN IT", LOOK.Gold, 0.02, 0.44, 0.6, 0.055, GuildKit.LEFT)
	local rows: { { amount: TextLabel, base: number, before: string, after: string } } = {}
	local function source(name: string, base: number, before: string, after: string, onGo: () -> ())
		local y = 0.51 + #rows * 0.103
		local row = GuildTheme.plate(`Source{#rows + 1}`, at(0.01, y), at(0.98, 0.093), content, 7)
		SuperheroTheme.stroke(row, C.Ink, 2)
		text(row, "Name", name, C.White, 0.02, 0.23, 0.4, 0.54, GuildKit.LEFT)
		GuildKit.icon(row, "Icon", UiIcons.Guild.Valor, 0.465, 0.5, 0.8, 9)
		local amount = text(row, "Amount", "", LOOK.Gold, 0.5, 0.23, 0.34, 0.54, GuildKit.LEFT)
		local go = MoreKit.button("Go", "GO", at(0.86, 0.09), at(0.13, 0.82), row, "Blue", 9)
		go.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			window.hide()
			onGo()
		end)
		table.insert(rows, { amount = amount, base = base, before = before, after = after })
	end
	source("TODAY'S MISSIONS", 0, "", " A DAY", function()
		context.go("Missions", 1)
	end)
	source("THE GUILD'S WEEK", GuildConfig.WEEKLY_VALOR, "", " A MISSION", function()
		context.go("Missions", 1)
	end)
	source("GUILD BOSS", GuildConfig.FIGHT_VALOR, "", " A FIGHT", function()
		context.go("War")
	end)
	local most = 0
	for _, patrol in GuildConfig.PATROLS do
		most = math.max(most, patrol.valor)
	end
	source("CITY PATROL", most, "UP TO ", " EACH", function()
		context.go("Missions", 2)
	end)
	local elite = text(content, "Elite", "", C.PurpleLight, 0.05, 0.935, 0.9, 0.048)

	window.update = function()
		local view, guild = context.view, context.guild
		if view == nil or guild == nil then
			return
		end
		local part, live = view.guild, context.live()
		if live then
			local mine = part.season == GuildRules.clock(context.now()).season
			local tier, into, need = GuildClaims.tier(if mine then part.valor else 0)
			showPass(
				into / need,
				if tier >= TIERS then "EVERY TIER REACHED" else `{commas(into)}/{commas(need)} TO TIER {tier + 1}`
			)
		else
			showPass(0, GuildKit.closed(context.now()))
		end
		local level, into, need = GuildRules.level(guild.xp)
		local full = level >= GuildConfig.LEVEL_MOST
		showGuild(
			if full then 1 else into / need,
			if full then `LEVEL {level}` else `{commas(into)}/{commas(need)} TO LEVEL {level + 1}`
		)
		local today = 0
		for _, mission in GuildClaims.dailies(live) do
			today += mission.valor
		end
		rows[1].base = today
		for index, row in rows do
			local closed = index == 3 and not live
			row.amount.Text = if closed
				then GuildKit.closed(context.now())
				else row.before .. GuildKit.valor(row.base, GuildClaims.bonus(part, row.base)) .. row.after
		end
		elite.Text = if part.elite
			then `YOUR ELITE ADDS {GuildConfig.ELITE_VALOR}% ON YOUR PASS`
			else `ELITE GIVES {GuildConfig.ELITE_VALOR}% MORE ON YOUR PASS`
	end
	return window
end

return ValorWindow
