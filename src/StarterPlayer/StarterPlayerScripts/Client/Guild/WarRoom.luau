--!strict
-- The WAR ROOM: this week's guild boss on the big screen, in its own arena, with the HP the whole guild shares and how
-- long it stays; who hit it hardest and what the whole guild dealt this week; under them the bosses of the next weeks
-- in the shadows, each with its days (owner, 2026-12-30); FIGHT and the crates its falls left. Without a fight left,
-- FIGHT is GET MORE (TicketsWindow), which the + beside it opens any time. ABILITIES says what the boss does
-- (BossWindow), GUILD RACE is the week's damage against every other guild's (LadderWindow).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildBoss = require(ReplicatedStorage.Features.Guild.GuildBoss)
local GuildClaims = require(ReplicatedStorage.Features.Guild.GuildClaims)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local AssetLoader = require(script.Parent.Parent.UI.AssetLoader)
local BattleArt = require(script.Parent.Parent.Battle.BattleArt)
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
local HITTERS = 5
-- Between two bosses of the lineup.
local CARD_GAP = 0.012
-- Between two buttons of the row at the bottom.
local BUTTON_GAP = 0.02
-- The part of an arena's picture that shows: down to where the fighters stand.
local ARENA_TOP, ARENA_HIGH = 40, 460
local ARENA_LIT, ARENA_DARK = Color3.fromRGB(214, 208, 224), Color3.fromRGB(82, 76, 110)

local WarRoom = {}

local function arenaPicture(parent: Frame, z: number): ImageLabel
	return GuildTheme.picture("Arena", "", at(0, 0), at(1, 1), parent, z, Enum.ScaleType.Crop)
end

local function setArena(picture: ImageLabel, boss: GuildBoss.Boss, dark: boolean)
	local art = SpriteSheets.backgrounds[boss.background]
	picture.Image = if art then art.image else ""
	if art then
		picture.ImageRectOffset, picture.ImageRectSize = Vector2.new(0, ARENA_TOP), Vector2.new(art.size.X, ARENA_HIGH)
	end
	picture.ImageColor3 = if dark then ARENA_DARK else ARENA_LIT
end

-- A shade that fades out, `turn` degrees from left to right.
local function shadow(parent: Frame, position: UDim2, size: UDim2, turn: number, z: number)
	local shade = MoreKit.frame("Shadow", position, size, parent, z)
	shade.BackgroundColor3, shade.BackgroundTransparency = LOOK.Pit, 0
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.55, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Rotation = turn
	fade.Parent = shade
end

function WarRoom.create(parent: Frame, context: GuildKit.Context): GuildKit.Page
	local frame = GuildKit.room(parent, "War", "WAR ROOM", function()
		context.go("Headquarters")
	end)

	-- The big screen: the boss in its own arena.
	local screen = GuildTheme.card("Screen", at(0.04, 0.14), at(0.605, 0.475), frame, 6)
	local stage = MoreKit.frame("Stage", at(0.008, 0.016), at(0.984, 0.968), screen, 6)
	stage.ClipsDescendants = true
	local arena = arenaPicture(stage, 6)
	local boss = GuildKit.figure(stage, 0.69, 0.82, 0.24, 8, false, 0)
	-- Dark behind the words and the HP.
	shadow(stage, at(0, 0), at(0.62, 1), 0, 7)
	shadow(stage, at(0, 0.62), at(1, 0.38), -90, 10)
	local bossName = text(stage, "Name", "", C.White, 0.03, 0.06, 0.52, 0.15, LEFT, 11)
	local bossTitle = text(stage, "Title", "", LOOK.Words, 0.03, 0.225, 0.5, 0.068, LEFT, 11)
	local level = text(stage, "Level", "", LOOK.Gold, 0.03, 0.335, 0.3, 0.1, LEFT, 11)
	local stays = text(stage, "Stays", "", C.AmberLight, 0.03, 0.455, 0.36, 0.068, LEFT, 11)
	local abilities = MoreKit.button("Abilities", "ABILITIES", at(0.03, 0.6), at(0.235, 0.17), stage, "Cobalt", 11)
	abilities.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		context.showBoss()
	end)
	local hp = SuperheroTheme.meter({
		name = "Hp",
		position = at(0.03, 0.835),
		size = at(0.94, 0.115),
		parent = stage,
		fillLight = C.CrimsonLight,
		fillMain = C.CrimsonDeep,
		text = "",
		zIndex = 11,
	})
	local soon = text(stage, "Soon", "OPENS SOON", LOOK.Gold, 0.03, 0.82, 0.94, 0.13, nil, 12)

	-- Who hit it hardest this season.
	local board = GuildTheme.card("Board", at(0.657, 0.14), at(0.303, 0.475), frame, 6)
	text(board, "Title", "TOP DAMAGE", LOOK.Gold, 0.05, 0.04, 0.9, 0.095)
	local empty = text(board, "Empty", "NOBODY YET.\nHIT IT FIRST!", LOOK.Soft, 0.1, 0.38, 0.8, 0.19)
	local rows = {}
	for index = 1, HITTERS do
		local y = 0.16 + (index - 1) * 0.136
		local row = MoreKit.frame(`Row{index}`, at(0.045, y), at(0.91, 0.126), board, 8)
		local place = text(row, "Place", tostring(index), LOOK.Soft, 0, 0.2, 0.08, 0.6)
		local face = GuildKit.portrait(row, at(0.095, 0.02), at(0.16, 0.96), 8)
		local name = text(row, "Name", "", C.White, 0.27, 0.2, 0.42, 0.6, LEFT)
		local dealt = text(row, "Dealt", "", LOOK.Gold, 0.7, 0.2, 0.3, 0.6, RIGHT)
		place.TextColor3 = if index == 1 then LOOK.Gold else LOOK.Soft
		rows[index] = { frame = row, face = face, name = name, dealt = dealt }
	end

	-- What all of them dealt in the week's race.
	local total = GuildTheme.pit("Total", at(0.045, 0.85), at(0.91, 0.12), board, 7)
	SuperheroTheme.stroke(total, LOOK.Gold, 2)
	text(total, "Word", "GUILD THIS WEEK", LOOK.Words, 0.04, 0.24, 0.52, 0.52, LEFT)
	local totalDealt = text(total, "Dealt", "", LOOK.Gold, 0.58, 0.18, 0.38, 0.64, RIGHT)

	-- Who comes when: this week's boss in the light, the next ones in the shadows, each over the days it stays.
	local lineup = {}
	local width = (0.92 - (#GuildBoss.BOSSES - 1) * CARD_GAP) / #GuildBoss.BOSSES
	for index = 1, #GuildBoss.BOSSES do
		local card = GuildTheme.card(
			`Week{index}`,
			at(0.04 + (index - 1) * (width + CARD_GAP), 0.63),
			at(width, 0.195),
			frame,
			6,
			0.26
		)
		local inside = MoreKit.frame("View", at(0.014, 0.03), at(0.972, 0.94), card, 6)
		inside.ClipsDescendants = true
		local place = arenaPicture(inside, 6)
		local figure = GuildKit.figure(inside, 0.75, 0.86, 0.34, 7, false, index * 0.27)
		shadow(inside, at(0, 0), at(0.7, 1), 0, 9)
		local name = text(inside, "Name", "", LOOK.Soft, 0.045, 0.1, 0.52, 0.19, LEFT, 11)
		local now = text(inside, "Now", "THIS WEEK", LOOK.Gold, 0.045, 0.33, 0.4, 0.13, LEFT, 11)
		local band = MoreKit.frame("Band", at(0, 0.7), at(1, 0.3), inside, 10)
		band.BackgroundColor3, band.BackgroundTransparency = LOOK.Pit, 0.12
		local days = text(band, "Days", "", LOOK.Words, 0.03, 0.17, 0.94, 0.66, nil, 11)
		lineup[index] = { card = card, arena = place, figure = figure, name = name, now = now, days = days }
	end
	-- The first `count` cards, in the middle.
	local function centreLineup(count: number)
		local from = 0.5 - (count * (width + CARD_GAP) - CARD_GAP) / 2
		for index, made in lineup do
			made.card.Visible = index <= count
			made.card.Position = at(from + (index - 1) * (width + CARD_GAP), made.card.Position.Y.Scale)
		end
	end

	-- The one thing to do here is FIGHT; crates join it when they wait.
	local fight = MoreKit.button("Fight", "FIGHT", at(0.36, 0.84), at(0.28, 0.1), frame, "Red", 10)
	local more = MoreKit.button("MoreFights", "+", at(0.65, 0.845), at(0.052, 0.09), frame, "Green", 10)
	more.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		context.showTickets()
	end)
	-- On a dark strip: the room's desk lies behind it.
	local leftBack = GuildTheme.pit("LeftBack", at(0.22, 0.946), at(0.56, 0.044), frame, 6)
	local left = text(frame, "Left", "", LOOK.Words, 0.23, 0.95, 0.54, 0.036)
	local crates = MoreKit.button("Crates", "", at(0.04, 0.845), at(0.28, 0.09), frame, "Green", 10)
	local crate = GuildTheme.picture("Crate", UiIcons.Guild.Crate, at(0.02, 0.5), at(0.22, 1.15), crates.root, 13)
	crate.AnchorPoint = Vector2.new(0, 0.5)
	crates.label.Position = at(0.25, crates.label.Position.Y.Scale)
	crates.label.Size = at(0.7, crates.label.Size.Y.Scale)
	local top = MoreKit.button("Top", "GUILD RACE", at(0.72, 0.845), at(0.24, 0.09), frame, "Cobalt", 10)
	local prizeDot = GuildKit.dot(top.root, 0.98, 0.06, 15)
	top.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		context.showLadder()
	end)
	crates.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		context.send("Crates")
	end)
	-- Side by side in the middle of the room, however many of them show. `gap`: to the one before it.
	local buttons = {
		{ root = crates.root, gap = BUTTON_GAP },
		{ root = fight.root, gap = BUTTON_GAP },
		{ root = more.root, gap = BUTTON_GAP / 2 },
		{ root = top.root, gap = BUTTON_GAP },
	}
	local function centreButtons()
		local wide = 0
		for _, button in buttons do
			if button.root.Visible then
				wide += (if wide > 0 then button.gap else 0) + button.root.Size.X.Scale
			end
		end
		local x = 0.5 - wide / 2
		local first = true
		for _, button in buttons do
			if button.root.Visible then
				x += if first then 0 else button.gap
				first = false
				button.root.Position = at(x, button.root.Position.Y.Scale)
				x += button.root.Size.X.Scale
			end
		end
	end

	-- The day's boss fights left, how many a day has, and the tickets; 0 while the boss is closed.
	local function fightsLeft(): (number, number, number)
		local view, guild = context.view, context.guild
		if view == nil or guild == nil or not context.live() then
			return 0, 0, 0
		end
		local count, all = GuildClaims.fights(view.guild, guild.perks, GuildRules.clock(context.now()).day)
		return count, all, view.guild.tickets
	end
	fight.root.Activated:Connect(function()
		local count, _, tickets = fightsLeft()
		if count + tickets > 0 then
			SoundPlayer.play("ui_click")
			context.fight()
		elseif context.live() then
			SoundPlayer.play("ui_click")
			context.showTickets()
		else
			SoundPlayer.play("ui_error")
			context.toast(
				if GuildRules.clock(context.now()).over then "THE SEASON HAS ENDED" else "THE BOSS OPENS SOON",
				false
			)
		end
	end)

	-- Whose week it is. A new boss can come while this page is open.
	local shown = ""
	local function face()
		local now, live = context.now(), context.live()
		local over = GuildRules.clock(now).over
		local this, starts = GuildBoss.coming(now, live, 0)
		stays.Text = if starts then `LEAVES IN {GuildKit.time(starts + GuildConfig.WEEK - now)}` else ""
		local key = `{this.id} {starts} {live} {over}`
		if key == shown then
			return
		end
		shown = key
		if live then
			AssetLoader.want(BattleArt.boss(this), AssetLoader.NEXT_FIGHT)
		end
		setArena(arena, this, not live)
		boss.showEnemy(this.id, not live)
		bossName.Text, bossTitle.Text = string.upper(this.name), this.title
		local count = 0
		for index, card in lineup do
			-- After the last season: the four who were here last, in their order.
			local coming, from, comes = GuildBoss.coming(now, live, if over then #lineup - index else index - 1)
			local dark = not over and (index > 1 or not live)
			count += if comes then 1 else 0
			setArena(card.arena, coming, dark)
			card.figure.showEnemy(coming.id, dark)
			card.name.Text = string.upper(coming.name)
			local current = index == 1 and live
			card.now.Visible = current
			card.name.TextColor3 = if current or over then C.White else LOOK.Soft
			card.days.TextColor3 = if current then LOOK.Gold else LOOK.Words
			GuildTheme.trim(card.card, current)
			card.days.Text = if from then GuildText.dates(from, from + GuildConfig.WEEK) else `WEEK {index}`
		end
		centreLineup(count)
	end

	local function clock()
		face()
		local count, all, tickets = fightsLeft()
		local now, live = context.now(), context.live()
		local season = GuildRules.clock(now)
		local owned = `{SuperheroTheme.withCommas(tickets)} TICKET{if tickets == 1 then "" else "S"}`
		left.Text = if not live
			then ""
			elseif count > 0 and tickets > 0 then `{count}/{all} FIGHTS TODAY  •  {owned}`
			elseif tickets > 0 then `{owned}  •  FREE FIGHTS IN {GuildKit.time(86400 - now % 86400)}`
			elseif count > 0 then `{count}/{all} FIGHTS TODAY  •  SEASON ENDS IN {GuildKit.time(
				season.endsAt - now
			)}`
			else `NEW FIGHTS IN {GuildKit.time(86400 - now % 86400)}`
		leftBack.Visible = left.Text ~= ""
		local ready = count + tickets > 0
		fight.setText(if season.over then "SEASON ENDED" elseif ready or not live then "FIGHT" else "GET MORE")
		fight.setPalette(MoreKit.PALETTES[if ready then "Red" elseif live then "Gold" else "Slate"])
		more.root.Visible = live and ready
		centreButtons()
	end

	local function update()
		local view, guild = context.view, context.guild
		if view == nil or guild == nil then
			return
		end
		-- What the guild reached stays up after the season.
		local live, over = context.live(), GuildRules.clock(context.now()).over
		soon.Visible = not live
		soon.Text = GuildKit.closed(context.now())
		hp.track.Visible, level.Visible, stays.Visible = live, live or over, live
		level.Text = if over then `REACHED LEVEL {guild.boss.level}` else `LEVEL {guild.boss.level}`
		hp.setValue(guild.boss.hp / guild.boss.maxHp)
		if hp.label then
			hp.label.Text = `{GuildText.short(guild.boss.hp)} / {GuildText.short(guild.boss.maxHp)}`
		end
		local hitters: { any } = {}
		for _, member in guild.members do
			if member.dealt > 0 and (live or over) then
				table.insert(hitters, member)
			end
		end
		table.sort(hitters, function(a, b)
			return a.dealt > b.dealt
		end)
		local week = GuildRules.clock(context.now()).week
		totalDealt.Text = GuildText.short(if guild.card.raceWeek == week then guild.card.raced else 0)
		total.Visible = live
		local prize = #view.guild.won > 0
		prizeDot.Visible = prize
		top.setText(if prize then "RACE PRIZE!" else "GUILD RACE")
		top.setPalette(MoreKit.PALETTES[if prize then "Green" else "Cobalt"])
		empty.Visible = #hitters == 0
		empty.Text = if over then "NOBODY HIT IT" else "NOBODY YET.\nHIT IT FIRST!"
		for index, row in rows do
			local member = hitters[index]
			row.frame.Visible = member ~= nil
			if member then
				row.face(member.icon)
				row.name.Text = member.name
				row.dealt.Text = GuildText.short(member.dealt)
			end
		end
		local waiting = if live or over then GuildClaims.crates(view.guild, guild) else 0
		crates.root.Visible = waiting > 0
		crates.setText(if waiting == 1 then "OPEN 1 CRATE" else `OPEN {waiting} CRATES`)
		clock()
	end
	return {
		frame = frame,
		room = "War",
		update = update,
		clock = clock,
		animate = function(elapsed: number)
			boss.animate(elapsed)
			for _, card in lineup do
				card.figure.animate(elapsed)
			end
		end,
	}
end

return WarRoom
