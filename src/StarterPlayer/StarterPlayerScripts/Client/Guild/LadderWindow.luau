--!strict
-- THE GUILD RACE (GuildConfig.RACE): the damage every guild dealt to the week's boss, the most first, and what the
-- places get, with the player's own row marked. Their guild stays at the bottom, and a race that's over pays on top. A
-- tap looks inside a guild.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildBoss = require(ReplicatedStorage.Features.Guild.GuildBoss)
local GuildClaims = require(ReplicatedStorage.Features.Guild.GuildClaims)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local GuildTypes = require(ReplicatedStorage.Features.Guild.GuildTypes)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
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
local MEDALS = { LOOK.Gold, Color3.fromRGB(206, 218, 238), Color3.fromRGB(224, 150, 92) }

-- The prizes' columns: where each starts and how wide it is.
local COLUMNS = {
	{ key = "bags", name = "BAGS", x = 0.27, width = 0.13 },
	{ key = "mythicTokens", name = "MYTHIC TOKENS", x = 0.42, width = 0.16 },
	{ key = "gems", name = "GEMS", x = 0.6, width = 0.2 },
	{ key = "tokens", name = "GUILD TOKENS", x = 0.82, width = 0.16 },
}
local HEAD, ROW_GAP = 0.105, 0.012

local LadderWindow = {}

-- What every row of the race gets, under `parent`. Returns the way to mark the player's.
local function prizeTable(parent: Frame): (row: number?) -> ()
	local icons: { [string]: string } = {
		bags = UiIcons.Guild.SmallBags[GuildKit.bag().id] or "",
		mythicTokens = UiIcons.MythicToken,
		gems = UiIcons.Gem,
		tokens = UiIcons.Guild.Token,
	}
	text(parent, "Each", "EACH MEMBER GETS", LOOK.Soft, 0.015, 0.02, 0.23, HEAD * 0.62, LEFT)
	for _, column in COLUMNS do
		text(parent, column.key, column.name, LOOK.Soft, column.x, 0.02, column.width, HEAD * 0.62)
	end
	local count = #GuildConfig.RACE
	local height = (1 - HEAD) / count
	local rows: { { edge: UIStroke, you: TextLabel } } = {}
	for index, race in GuildConfig.RACE do
		local row =
			GuildTheme.plate(`Row{index}`, at(0, HEAD + (index - 1) * height), at(1, height - ROW_GAP), parent, 7)
		local edge = SuperheroTheme.stroke(row, C.Ink, 2)
		text(row, "Name", race.name, MEDALS[index] or LOOK.Words, 0.015, 0.15, 0.17, 0.7, LEFT)
		local you = text(row, "You", "YOU", C.EmeraldLight, 0.195, 0.22, 0.07, 0.56, LEFT)
		for _, column in COLUMNS do
			local amount = (race.prize :: any)[column.key] or 0
			local cell = MoreKit.frame(column.key, at(column.x, 0.1), at(column.width, 0.8), row, 8)
			GuildKit.prizeStrip(cell, {
				{ icon = icons[column.key], amount = SuperheroTheme.withCommas(amount), name = column.name },
			}, at(0, 0), at(1, 1), 9, true)
		end
		rows[index] = { edge = edge, you = you }
	end
	return function(own: number?)
		for index, row in rows do
			local mine = index == own
			row.you.Visible = mine
			row.edge.Color = if mine then C.EmeraldLight else C.Ink
			row.edge.Thickness = if mine then 3 else 2
		end
	end
end

function LadderWindow.create(
	layer: Frame,
	context: GuildKit.Context
): (GuildKit.Window, (cards: { GuildTypes.Card }, standing: GuildTypes.Standing?) -> ())
	local window = GuildKit.window(layer, "GuildLadder", "GUILD RACE", at(0.82, 0.86))
	local content = window.content

	-- Whose week it is, and how long it goes on.
	local top = GuildTheme.plate("Boss", at(0.01, 0.035), at(0.98, 0.135), content, 6)
	SuperheroTheme.stroke(top, C.CrimsonLight, 2)
	local face = GuildTheme.picture("Face", "", at(0.012, 0.04), at(0.09, 0.92), top, 7)
	local bossName = text(top, "Name", "", C.White, 0.115, 0.13, 0.4, 0.42, LEFT)
	local ends = text(top, "Ends", "", C.AmberLight, 0.115, 0.6, 0.4, 0.28, LEFT)
	local standingsPage = MoreKit.frame("Standings", at(0, 0), at(1, 1), content, 5)
	local prizePage = MoreKit.frame("Prizes", at(0.01, 0.19), at(0.98, 0.625), content, 6)
	local function showTab(index: number)
		standingsPage.Visible, prizePage.Visible = index == 1, index == 2
	end
	local tabs = MoreKit.tabBar(top, { "GUILDS", "REWARDS" }, at(0.55, 0.14), at(0.435, 0.72), function(index: number)
		SoundPlayer.play("ui_click")
		showTab(index)
	end)
	local markPrize = prizeTable(prizePage)

	-- Over it, when the last one paid.
	local won = GuildTheme.plate("Won", at(0.01, 0.035), at(0.98, 0.135), content, 10)
	SuperheroTheme.stroke(won, LOOK.Gold, 3)
	text(won, "Title", "LAST RACE", LOOK.Words, 0.02, 0.16, 0.26, 0.26, LEFT, 12)
	local wonText = text(won, "Place", "", LOOK.Gold, 0.02, 0.46, 0.26, 0.4, LEFT, 12)
	local wonStrip: Frame? = nil
	local wonWeek = -1
	local claim = MoreKit.button("Claim", "CLAIM", at(0.78, 0.12), at(0.205, 0.76), won, "Green", 12)
	claim.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		context.send("Race")
	end)

	local empty = text(standingsPage, "Empty", "", LOOK.Soft, 0.1, 0.45, 0.8, 0.075)
	local list = MoreKit.list(standingsPage, at(0.01, 0.19), at(0.98, 0.62), window.scale, 0.088, 36, 84)

	local function size(card: GuildTypes.Card): string
		return `LEVEL {card.level}  •  {card.members}/{card.slots} MEMBERS`
	end
	-- A guild in the race. `right`: where its damage ends.
	local function fillRow(
		row: Frame,
		place: string,
		card: GuildTypes.Card,
		raced: number,
		about: string,
		right: number
	)
		text(row, "Place", place, MEDALS[tonumber(place) or 0] or LOOK.Soft, 0.01, 0.22, 0.075, 0.56)
		local _, showBanner = GuildTheme.banner(at(0.095, 0.05), at(0.07, 0.9), row, 8)
		showBanner(card.banner)
		text(row, "Name", card.name, C.White, 0.17, 0.14, 0.3, 0.42, LEFT)
		text(row, "About", about, LOOK.Soft, 0.17, 0.59, 0.3, 0.28, LEFT)
		text(row, "Damage", GuildText.short(raced), LOOK.Gold, right - 0.17, 0.22, 0.17, 0.56, RIGHT)
	end

	-- The player's own guild, always in sight.
	local mine = GuildTheme.plate("Mine", at(0.01, 0.83), at(0.98, 0.135), content, 6)
	SuperheroTheme.stroke(mine, LOOK.Gold, 3)
	local standing: GuildTypes.Standing? = nil
	-- The week the guilds were asked for.
	local asked: number? = nil

	local function update()
		local view, guild = context.view, context.guild
		local now = context.now()
		local season = GuildRules.clock(now)
		local boss, over = GuildBoss.at(if season.over then season.endsAt - 1 else now)
		local art = SpriteSheets.enemies[boss.id]
		face.Image = if art then art.icon.image else ""
		bossName.Text = string.upper(boss.name)
		ends.Text = if season.over then GuildKit.closed(now) else `ENDS IN {GuildKit.time(over - now)}`

		local paid = if view then view.guild.won[1] else nil
		won.Visible, top.Visible = paid ~= nil, paid == nil
		if paid and (wonStrip == nil or wonWeek ~= paid.week) then
			wonWeek = paid.week
			if wonStrip then
				wonStrip:Destroy()
			end
			local row = GuildRules.raceRow(paid.place, paid.share)
			wonText.Text = if paid.place > 0
				then GuildText.place(paid.place)
				elseif row < #GuildConfig.RACE then GuildConfig.RACE[row].name
				else "EVERYONE'S PRIZE"
			local parts = GuildKit.prizeParts(GuildConfig.RACE[row].prize)
			wonStrip = GuildKit.prizeStrip(won, parts, at(0.31, 0.12), at(0.45, 0.76), 12, true)
		end

		mine:ClearAllChildren()
		SuperheroTheme.corner(mine, 3)
		SuperheroTheme.gradient(mine, LOOK.PlateTop, LOOK.PlateBottom, 90)
		SuperheroTheme.stroke(mine, LOOK.Gold, 3)
		if view and guild then
			local week = GuildRules.clock(now).week
			local raced = if guild.card.raceWeek == week then guild.card.raced else 0
			local row = if standing then GuildRules.raceRow(standing.place, standing.share) else nil
			local place = if raced <= 0 or not context.live()
				then "-"
				elseif standing and standing.place > 0 then tostring(standing.place)
				elseif row then GuildConfig.RACE[row].name
				else "..."
			local fought = GuildClaims.raceFights(view.guild, guild.card.id, week)
			local need = GuildConfig.RACE_FIGHTS
			local about = if season.over
				then size(guild.card)
				elseif fought >= need then "PRIZE ON MONDAY"
				else `{fought}/{need} FIGHTS FOR A PRIZE`
			fillRow(mine, place, guild.card, raced, about, if row then 0.62 else 0.985)
			markPrize(row)
			if row then
				local parts = GuildKit.prizeParts(GuildConfig.RACE[row].prize)
				GuildKit.prizeStrip(mine, parts, at(0.64, 0.1), at(0.35, 0.8), 9, true)
			end
		end
	end
	-- A new race began with the window open: its guilds, not the last one's.
	window.update = function()
		if window.isOpen() and asked ~= nil and asked ~= GuildRules.clock(context.now()).week then
			window.show()
			return
		end
		update()
	end

	local rows: { GuiObject } = {}
	local function fill(new: { GuildTypes.Card }?, itsStanding: GuildTypes.Standing?)
		standing = itsStanding
		for _, row in rows do
			row:Destroy()
		end
		table.clear(rows)
		empty.Text = if new == nil
			then "COUNTING..."
			elseif #new > 0 then ""
			elseif GuildRules.clock(context.now()).over then GuildKit.closed(context.now())
			else "NO GUILD HIT THE BOSS YET"
		for order, card in new or {} do
			local row = GuildTheme.plate(`Guild{order}`, UDim2.new(), UDim2.fromOffset(10, 10), list.frame, 7)
			row.LayoutOrder = order
			local own = context.guild ~= nil and context.guild.card.id == card.id
			SuperheroTheme.stroke(row, if own then LOOK.Gold else C.Ink, 2)
			fillRow(row, tostring(order), card, card.raced, size(card), 0.985)
			GuildKit.veil(row, 13, function()
				context.inspect(card.id)
			end)
			table.insert(rows, row)
		end
		list.layout()
		update()
	end
	local base = window.show
	window.show = function()
		-- (First: showing it updates it.)
		asked = GuildRules.clock(context.now()).week
		tabs.select(1)
		showTab(1)
		fill(nil)
		base()
		context.send("Ladder")
	end
	return window, fill
end

return LadderWindow
